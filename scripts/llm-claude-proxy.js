// LLM Claude Proxy
//
// Faux endpoint OpenAI /chat/completions pour le BYOK de VS Code Copilot.
// Au lieu de relayer vers un provider, chaque requête est transmise à
// `claude -p` : une conversation Copilot = une session Claude.
//
// Usage : node scripts/llm-claude-proxy.js   (PORT=4001, CWD=/chemin/projet, CLAUDE_ARGS="--model sonnet", DEBUG=1)
// Dossier de travail : le workspace VS Code courant, extrait du system prompt
// de Copilot (<workspace_info>) ; CWD n'est qu'un repli.
// Mode de permission : déduit du mode Copilot (voir detectMode) :
//   agent -> auto, plan -> plan, ask -> default sans outils d'écriture.
// Config Copilot : URL de base http://localhost:4001
//
// Seuls les messages `user` de Copilot comptent : le system prompt, les
// messages assistant et les tool calls sont ignorés. Claude garde son propre
// historique via --resume.
// Exception : l'inline chat (Ctrl+I), traité à part (voir handleInline).

const http = require("http");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const { spawn } = require("child_process");

const PORT = Number(process.env.PORT) || 4001;
// Dossier de travail de repli si le workspace n'est pas détecté.
const CWD = process.env.CWD || process.cwd();
const EXTRA_ARGS =(process.env.CLAUDE_ARGS || "").split(/\s+/).filter(Boolean);

// --- Mapping conversation -> session ID (en mémoire, perdu au redémarrage) ---

const sessions = {};

// --- Helpers ----------------------------------------------------------------

function textOf(content) {
  if (typeof content === "string") return content;
  if (Array.isArray(content)) {
    return content
      .filter((p) => p && p.type === "text")
      .map((p) => p.text)
      .join("\n");
  }
  return "";
}

// Texte réel de l'utilisateur. Au tour courant, Copilot l'enveloppe dans
// <prompt> (ou <userRequest>) après les instructions et pièces jointes ; dans
// l'historique, il renvoie le texte nu. On extrait donc la dernière balise en
// fin de message (un fichier joint peut lui-même contenir "<prompt>").
// Sépare un message Copilot en { text, attachments } : le texte nu (stable,
// sert à la clé) et le bloc <attachments> du tour courant (vide dans
// l'historique). Les instructions qui précèdent sont ignorées.
function split(text) {
  // Contexte injecté par Copilot CLI : parfois dans un message user à part,
  // placé après celui de l'utilisateur.
  const t = text.replace(/<(system_reminder|current_datetime)>[\s\S]*?<\/\1>/g, "").trim();
  // Fichiers tagués : traités comme des pièces jointes, hors de la clé.
  const tagged = t.match(/<tagged_files>[\s\S]*<\/tagged_files>$/);
  if (tagged) return { text: t.slice(0, tagged.index).trim(), attachments: tagged[0] };
  for (const tag of ["prompt", "userRequest"]) {
    const close = `</${tag}>`;
    if (!t.endsWith(close)) continue;
    const start = t.lastIndexOf(`<${tag}>`);
    if (start < 0) continue;
    const before = t.slice(0, start);
    const a0 = before.indexOf("<attachments>");
    const a1 = before.lastIndexOf("</attachments>");
    return {
      text: t.slice(start + tag.length + 2, t.length - close.length).trim(),
      attachments: a0 >= 0 && a1 > a0 ? before.slice(a0, a1 + "</attachments>".length) : "",
    };
  }
  return { text: t, attachments: "" };
}

// Dossier du workspace : Copilot liste les dossiers ouverts
// ("following folders:\n- /chemin"), parfois dans un message user. On scanne
// tous les messages, puis on remonte à la racine git d'un filePath joint ;
// sinon repli sur CWD.
const isDir = (d) => {
  if (!path.isAbsolute(d)) return false
  try {
    return fs.statSync(d).isDirectory();
  } catch {
    return false;
  }
};
function gitRoot(file) {
  let dir = path.dirname(file);
  while (dir !== path.dirname(dir)) {
    if ([".git", "package.json"].some((f) => fs.existsSync(path.join(dir, f)))) return dir;
    dir = path.dirname(dir);
  }
  return null;
}
function detectCwd(messages) {
  const all = messages.map((m) => textOf(m.content)).join("\n");
   const sys = messages
     .filter((m) => m.role === "system" || m.role === "developer")
     .map((m) => textOf(m.content))
     .join("\n")
   for (const m of sys.matchAll(/(?:current working directory|git repository root)\s*:\s*(.+?)\s*$/gim)) {
     if (isDir(m[1])) return m[1]
   }
  const block = all.match(/following folders:\s*\n((?:\s*-\s*.+\n?)+)/i);
  const candidates = block ? [...block[1].matchAll(/^\s*-\s*(.+?)\s*$/gm)].map((m) => m[1]) : [];
  for (const c of candidates) {
    const dir = c.replace(/^["'`]|["'`]$/g, "").replace(/\s+\(.*\)$/, "");
    if (isDir(dir)) return dir;
  }
  for (const m of all.matchAll(/filePath="([^"]+)"/g)) {
    if (!path.isAbsolute(m[1])) continue;
    const root = gitRoot(m[1]);
    if (root) return root;
    if (isDir(path.dirname(m[1]))) return path.dirname(m[1]);
  }
  return CWD;
}

// Mode Copilot -> options Claude. Copilot ne transmet pas le mode
// explicitement : on le déduit des outils exposés (agent = outils d'édition /
// terminal) et du system prompt (plan). À affiner avec DEBUG=1 si besoin.
const WRITE_TOOLS =
  /^(bash|edit|create)$|replace_string|edit_file|create_file|apply_patch|insert_edit|run_in_terminal|multi_replace/i
function detectMode(body) {
  const tools = (body.tools || []).map((t) => t.function?.name || t.name || "");
  const sys = (body.messages || [])
    .filter((m) => m.role === "system" || m.role === "developer")
    .map((m) => textOf(m.content))
    .join("\n");
  let mode;
  if (/\bplan(ning)? (agent|mode)\b|\byou are (a |an )?(\w+ )?planning agent\b/i.test(sys)) mode = "plan";
  else if (tools.some((n) => WRITE_TOOLS.test(n))) mode = "agent";
  else mode = "ask";
  const args =
    mode === "agent"
      ? ["--permission-mode", "auto"]
      : mode === "plan"
        ? ["--permission-mode", "plan"]
        : ["--permission-mode", "default", "--disallowedTools", "Edit", "Write", "NotebookEdit"];
  return { mode, args, tools };
}

// Regroupe par tour les messages user consécutifs : Copilot en ajoute après
// celui de l'utilisateur (un par image jointe, contexte injecté).
function userTurns(messages) {
  const turns = [];
  let parts = [];
  const flush = () => {
    if (parts.length === 0) return;
    turns.push({
      text: parts.map((p) => p.text).filter(Boolean).join("\n\n"),
      attachments: parts.map((p) => p.attachments).filter(Boolean).join("\n\n"),
    });
    parts = [];
  };
  for (const m of messages) {
    if (m.role === "assistant" || m.role === "tool") flush();
    if (m.role !== "user") continue;
    const part = split(textOf(m.content));
    // Écarte les messages vides une fois le contexte injecté retiré.
    if (part.text || part.attachments) parts.push(part);
  }
  flush();
  return turns;
}

function json(res, status, body) {
  res.writeHead(status, { "content-type": "application/json" });
  res.end(JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on("data", (c) => chunks.push(c));
    req.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    req.on("error", reject);
  });
}

// File d'attente par conversation : une requête à la fois par session.
const queues = new Map();
function enqueue(key, task) {
  const prev = queues.get(key) || Promise.resolve();
  const next = prev.catch(() => {}).then(task);
  queues.set(key, next);
  next
    .finally(() => {
      if (queues.get(key) === next) queues.delete(key);
    })
    .catch(() => {});
  return next;
}

// Lance claude. onText reçoit les deltas ; résout avec { sessionId }.
function runClaude({ prompt, sessionId, onText, signal, cwd, modeArgs }) {
  return new Promise((resolve, reject) => {
    const args = [
      "-p",
      "--output-format",
      "stream-json",
      "--verbose",
      "--include-partial-messages",
      ...modeArgs,
      ...EXTRA_ARGS,
    ];
    if (sessionId) args.push("--resume", sessionId);

    const child = spawn("claude", args, { cwd, stdio: ["pipe", "pipe", "pipe"] });
    let stderr = "";
    let buffer = "";
    let newSessionId = sessionId;
    let hasText = false;
    let needSeparator = false;

    signal.addEventListener("abort", () => child.kill("SIGTERM"));

    child.stderr.on("data", (d) => (stderr += d));
    child.stdout.on("data", (d) => {
      buffer += d;
      let idx;
      while ((idx = buffer.indexOf("\n")) >= 0) {
        const line = buffer.slice(0, idx).trim();
        buffer = buffer.slice(idx + 1);
        if (!line) continue;
        let ev;
        try {
          ev = JSON.parse(line);
        } catch {
          continue;
        }
        if (ev.session_id) newSessionId = ev.session_id;
        if (ev.type !== "stream_event") continue;
        const e = ev.event;
        if (e.type === "content_block_start" && e.content_block?.type === "text" && hasText) {
          needSeparator = true;
        } else if (e.type === "content_block_delta" && e.delta?.type === "text_delta") {
          let text = e.delta.text;
          if (needSeparator) {
            text = "\n\n" + text;
            needSeparator = false;
          }
          hasText = true;
          onText(text);
        }
      }
    });

    child.on("error", reject);
    child.on("close", (code) => {
      if (code === 0) resolve({ sessionId: newSessionId });
      else reject(Object.assign(new Error(stderr.trim() || `claude exited with ${code}`), { code }));
    });

    child.stdin.end(prompt);
  });
}

// --- Inline chat (Ctrl+I) ----------------------------------------------------

// VS Code n'applique une modification que si le modèle répond par un tool call.
// Claude n'a ici aucun outil : il propose l'édition en sortie structurée, le
// proxy la traduit en tool call et VS Code l'applique (avec Accept / Discard).

// Par ordre de préférence : Copilot peut en proposer plusieurs.
const INLINE_EDIT_TOOLS = [
  "multi_replace_string_in_file",
  "replace_string_in_file",
  "apply_patch",
  "insert_edit_into_file",
];

// Volontairement générique : le system prompt de Copilot n'est pas transmis.
const INLINE_SYSTEM_PROMPT = `You are a coding assistant making a focused change to a single file.
You have no tools: you cannot read or write anything. Work only from the content provided.
Propose the change through the structured output:
- "arguments": the arguments of the edit operation described in the request. Make every change in this single operation. Text to be replaced must match the file exactly, including whitespace, and be unique in the file.
- "message": only when no change can or should be made, a short explanation. Omit "arguments" in that case.
Do not make changes unrelated to the request.`;

// Renvoie l'outil d'édition à utiliser si la requête vient de l'inline chat.
// Le system prompt de Copilot sert uniquement à la reconnaître.
function inlineEditTool(body) {
  const isInline = (body.messages || []).some(
    (m) => (m.role === "system" || m.role === "developer") && /quick, inline code changes/i.test(textOf(m.content)),
  );
  if (!isInline) return null;
  const tools = (body.tools || []).map((t) => t.function || t);
  return INLINE_EDIT_TOOLS.map((name) => tools.find((t) => t.name === name)).find(Boolean) || null;
}

// Toute la conversation hors system : fichier, sélection, demande et, lors d'un
// nouvel essai, les éditions précédentes et leurs résultats.
function inlinePrompt(messages, tool) {
  const conversation = messages
    .filter((m) => m.role !== "system" && m.role !== "developer")
    .map((m) => {
      const calls = (m.tool_calls || []).map((c) => `Previous edit attempt: ${c.function.arguments}`);
      const text = [textOf(m.content), ...calls].filter(Boolean).join("\n");
      return m.role === "tool" ? `Result of previous edit attempt: ${text}` : text;
    })
    .join("\n\n");
  return `${conversation}\n\nEdit operation "${tool.name}": ${tool.description || ""}`;
}

// Un seul appel, sans session ni outils ; résout avec l'événement `result`.
function runClaudeInline({ prompt, schema, cwd, signal }) {
  return new Promise((resolve, reject) => {
    const args = [
      "-p",
      "--output-format",
      "json",
      "--tools",
      "",
      "--strict-mcp-config",
      "--no-session-persistence",
      "--system-prompt",
      INLINE_SYSTEM_PROMPT,
      "--json-schema",
      JSON.stringify(schema),
      ...EXTRA_ARGS,
    ];
    const child = spawn("claude", args, { cwd, signal, stdio: ["pipe", "pipe", "pipe"] });
    let stdout = "";
    let stderr = "";
    child.stdout.setEncoding("utf8").on("data", (d) => (stdout += d));
    child.stderr.on("data", (d) => (stderr += d));
    child.on("error", reject);
    child.on("close", (code) => {
      let result;
      try {
        result = JSON.parse(stdout);
      } catch {}
      if (code === 0 && result && !result.is_error) resolve(result);
      else reject(new Error(result?.result || stderr.trim() || `claude exited with ${code}`));
    });
    child.stdin.end(prompt);
  });
}

async function handleInline(body, tool, res) {
  const messages = body.messages || [];
  const prompt = inlinePrompt(messages, tool);
  const file = prompt.match(/The filepath is `([^`]+)`/)?.[1];
  const cwd = (file && path.isAbsolute(file) && gitRoot(file)) || CWD;
  console.log(`[inline] ${tool.name} (${cwd})`);

  const ac = new AbortController();
  res.on("close", () => {
    if (!res.writableFinished) ac.abort();
  });

  try {
    const result = await runClaudeInline({
      prompt,
      cwd,
      signal: ac.signal,
      schema: {
        type: "object",
        properties: { arguments: tool.parameters, message: { type: "string" } },
      },
    });
    const output = result.structured_output || {};
    const message = output.arguments
      ? { role: "assistant", content: "" }
      : { role: "assistant", content: output.message || result.result || "No change." };
    if (output.arguments) {
      message.tool_calls = [
        {
          id: "call_" + crypto.randomUUID(),
          type: "function",
          function: { name: tool.name, arguments: JSON.stringify(output.arguments) },
        },
      ];
    }
    if (process.env.DEBUG) console.log(`  output=${JSON.stringify(output)}`);

    const finish = output.arguments ? "tool_calls" : "stop";
    const base = {
      id: "chatcmpl-" + crypto.randomUUID(),
      created: Math.floor(Date.now() / 1000),
      model: body.model || "claude",
    };
    if (body.stream !== true) {
      return json(res, 200, {
        ...base,
        object: "chat.completion",
        choices: [{ index: 0, message, finish_reason: finish }],
        usage: { prompt_tokens: 0, completion_tokens: 0, total_tokens: 0 },
      });
    }
    const delta = message.tool_calls
      ? { ...message, tool_calls: message.tool_calls.map((c, index) => ({ index, ...c })) }
      : message;
    const chunk = (d, reason = null) =>
      `data: ${JSON.stringify({ ...base, object: "chat.completion.chunk", choices: [{ index: 0, delta: d, finish_reason: reason }] })}\n\n`;
    res.writeHead(200, { "content-type": "text/event-stream", "cache-control": "no-cache" });
    res.end(chunk(delta) + chunk({}, finish) + "data: [DONE]\n\n");
    console.log(`[inline] done (${finish})`);
  } catch (err) {
    console.error(`[inline] error: ${err.message}`);
    if (!res.destroyed) json(res, 502, { error: { message: err.message } });
  }
}

// --- Serveur ----------------------------------------------------------------

const server = http.createServer(async (req, res) => {
  const url = req.url
    .split("?")[0]
    .replace(/^\/api/, "")
    .replace(/^\/v1/, "");

  if (req.method === "GET" && url === "/models") {
    return json(res, 200, {
      object: "list",
      data: [{ id: "claude", object: "model", owned_by: "claude-cli" }],
    });
  }
  if (req.method !== "POST" || url !== "/chat/completions") {
    return json(res, 404, { error: "Route not proxied" });
  }

  let body;
  try {
    body = JSON.parse(await readBody(req));
  } catch {
    return json(res, 400, { error: "Invalid JSON" });
  }

  const inlineTool = inlineEditTool(body)
  if (inlineTool) return handleInline(body, inlineTool, res)

  const turns = userTurns(body.messages || []);
  if (turns.length === 0) return json(res, 400, { error: "No user message" });

  // À Claude : les pièces jointes du tour courant + le texte nu de l'utilisateur,
  // sans les instructions de Copilot.
  const last = turns[turns.length - 1];
  const prompt = last.attachments ? `${last.attachments}\n\n${last.text}` : last.text;

  // Copilot CLI donne un ID de conversation dans son system prompt
  // ("Session folder: .../session-state/<uuid>") : c'est la clé idéale.
  // Sinon, chaînage : la session est enregistrée sous le hash du dernier tour
  // user et retrouvée au tour suivant via l'avant-dernier. Le premier message
  // n'est pas stable d'un tour à l'autre (Copilot ré-injecte du contexte).
  const convId = (body.messages || [])
    .filter((m) => m.role === "system" || m.role === "developer")
    .map((m) => textOf(m.content))
    .join("\n")
    .match(/Session folder:.*\/session-state\/([0-9a-f-]{36})/i)?.[1];
  const hashes = turns.map((t) => crypto.createHash("sha256").update(t.text).digest("hex"));
  const curKey = convId || hashes[hashes.length - 1];
  const prevKey = convId || (hashes.length > 1 ? hashes[hashes.length - 2] : null);
  const key = prevKey || curKey;
  if (process.env.DEBUG) {
    console.log(`  roles: ${(body.messages || []).map((m) => m.role).join(",")}`);
    console.log(turns.map((t, i) => `  turn[${i}] ${hashes[i].slice(0, 8)} len=${t.text.length} text=${JSON.stringify(t.text.slice(0, 120))} … ${JSON.stringify(t.text.slice(-120))}`).join("\n"));
  }
  if (process.env.DEBUG) {
    const hints = (body.messages || [])
      .flatMap((m) => textOf(m.content).split("\n"))
      .filter((l) => /(directory|cwd|workspace|repository|folder).*\/\w/i.test(l))
    console.log(hints.map((l) => `  hint ${l.slice(0, 200)}`).join("\n"))
  }
  const cwd = detectCwd(body.messages || []);
  const { mode, args: modeArgs, tools } = detectMode(body);
  if (process.env.DEBUG) console.log(`  cwd=${cwd} mode=${mode} tools=${tools.join(",")}`);
  const model = body.model || "claude";
  const stream = body.stream === true;
  const id = "chatcmpl-" + crypto.randomUUID();
  const created = Math.floor(Date.now() / 1000);

  const ac = new AbortController();
  res.on("close", () => {
    if (!res.writableFinished) ac.abort();
  });

  const chunk = (delta, finish = null) =>
    `data: ${JSON.stringify({
      id,
      object: "chat.completion.chunk",
      created,
      model,
      choices: [{ index: 0, delta, finish_reason: finish }],
    })}\n\n`;

  await enqueue(key, async () => {
    let sessionId = prevKey ? sessions[prevKey] : undefined;
    console.log(`[${key.slice(0, 8)}] ${sessionId ? "resume " + sessionId : "new session"} (${mode}, ${cwd})`);

    let full = "";
    let started = false;
    const onText = (t) => {
      full += t;
      if (!stream) return;
      if (!started) {
        started = true;
        res.writeHead(200, {
          "content-type": "text/event-stream",
          "cache-control": "no-cache",
          connection: "keep-alive",
        });
        res.write(chunk({ role: "assistant", content: "" }));
      }
      res.write(chunk({ content: t }));
    };

    // DEBUG : appel à Claude désactivé, on renvoie à la place la conversation
    // reçue de Copilot et le prompt qui serait envoyé à Claude.
    const attempt = (sid) => runClaude({ prompt, sessionId: sid, onText, signal: ac.signal, cwd, modeArgs });
    // const attempt = async (sid) => {
    //   const conversation = (body.messages || [])
    //     .map((m, i) => `--- [${i}] ${m.role} ---\n${textOf(m.content) || JSON.stringify(m.content ?? m.tool_calls ?? '')}`)
    //     .join('\n\n');
    //   onText(
    //     `# Conversation reçue de Copilot (${(body.messages || []).length} messages)\n\n${conversation}\n\n` +
    //       `# Session\n\nclé: ${key}\n${sid ? 'resume ' + sid : 'nouvelle session'}\n` +
    //       `commande: claude -p --output-format stream-json --verbose --include-partial-messages${sid ? ' --resume ' + sid : ''}\n\n` +
    //       `# Prompt envoyé à Claude (stdin)\n\n${prompt}\n`
    //   );
    //   return { sessionId: sid };
    // };

    try {
      let result;
      try {
        result = await attempt(sessionId);
      } catch (err) {
        // Session introuvable : on repart sur une nouvelle session.
        if (sessionId && !full && !ac.signal.aborted) {
          console.log(`[${key.slice(0, 8)}] resume failed (${err.message}), new session`);
          delete sessions[prevKey];
          result = await attempt(undefined);
        } else {
          throw err;
        }
      }
      if (result.sessionId && sessions[curKey] !== result.sessionId) {
        sessions[curKey] = result.sessionId;
      }

      if (stream) {
        if (!started) {
          res.writeHead(200, { "content-type": "text/event-stream", "cache-control": "no-cache" });
          res.write(chunk({ role: "assistant", content: "" }));
        }
        res.write(chunk({}, "stop"));
        res.write("data: [DONE]\n\n");
        res.end();
      } else {
        json(res, 200, {
          id,
          object: "chat.completion",
          created,
          model,
          choices: [{ index: 0, message: { role: "assistant", content: full }, finish_reason: "stop" }],
          usage: { prompt_tokens: 0, completion_tokens: 0, total_tokens: 0 },
        });
      }
      console.log(`[${key.slice(0, 8)}] done`);
    } catch (err) {
      console.error(`[${key.slice(0, 8)}] error: ${err.message}`);
      if (res.writableEnded) return;
      if (started) {
        res.write(chunk({ content: `\n\n[claude error: ${err.message}]` }, "stop"));
        res.write("data: [DONE]\n\n");
        res.end();
      } else {
        json(res, 502, { error: { message: err.message } });
      }
    }
  });
});

server.listen(PORT, "127.0.0.1", () => console.log(`LLM Claude Proxy on http://localhost:${PORT}`))
