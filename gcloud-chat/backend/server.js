import express from "express";
import cors from "cors";
import { GoogleAuth } from "google-auth-library";

const PORT = process.env.PORT || 8080;
const PROJECT_ID = process.env.PROJECT_ID;
const REGION = process.env.REGION || "us-central1";
const ENDPOINT_ID = process.env.ENDPOINT_ID;
const MAX_HISTORY_TURNS = Number(process.env.MAX_HISTORY_TURNS || 10);
const MAX_TOKENS = Number(process.env.MAX_TOKENS || 512);
const ALLOWED_ORIGIN = process.env.ALLOWED_ORIGIN || "*";

if (!PROJECT_ID || !ENDPOINT_ID) {
  console.error(
    "Missing required env vars: PROJECT_ID and ENDPOINT_ID must be set " +
      "(ENDPOINT_ID comes from the Model Garden deployment, see infra/scripts/deploy_model_garden.sh)."
  );
  process.exit(1);
}

const auth = new GoogleAuth({
  scopes: ["https://www.googleapis.com/auth/cloud-platform"],
});

// In-memory conversation store, keyed by sessionId. Fine for a demo/single-instance
// deployment; swap for Firestore/Memorystore if you need durability or multiple instances.
const sessions = new Map();

const app = express();
app.use(cors({ origin: ALLOWED_ORIGIN }));
app.use(express.json({ limit: "1mb" }));

app.get("/api/health", (_req, res) => res.json({ status: "ok" }));

app.post("/api/chat", async (req, res) => {
  const { sessionId, message } = req.body || {};

  if (typeof sessionId !== "string" || !sessionId) {
    return res.status(400).json({ error: "sessionId is required" });
  }
  if (typeof message !== "string" || !message.trim()) {
    return res.status(400).json({ error: "message is required" });
  }

  const history = sessions.get(sessionId) || [];
  history.push({ role: "user", content: message });

  try {
    const reply = await callGemmaEndpoint(history);
    history.push({ role: "assistant", content: reply });
    // Keep only the last N turns (a turn = one user + one assistant message).
    sessions.set(sessionId, history.slice(-MAX_HISTORY_TURNS * 2));
    res.json({ reply });
  } catch (err) {
    console.error("Vertex AI call failed:", err);
    res.status(502).json({ error: "Failed to get a response from the model." });
  }
});

async function callGemmaEndpoint(messages) {
  const client = await auth.getClient();
  const accessToken = (await client.getAccessToken()).token;

  const url =
    `https://${REGION}-aiplatform.googleapis.com/v1/projects/${PROJECT_ID}` +
    `/locations/${REGION}/endpoints/${ENDPOINT_ID}:predict`;

  // Model Garden's default vLLM serving container for Gemma accepts an
  // OpenAI-chat-style payload wrapped in Vertex AI's `instances` envelope.
  // If your deployment uses a different serving container, adjust this
  // payload to match the sample request shown after `deploy_model_garden.sh` runs.
  const body = {
    instances: [
      {
        "@requestFormat": "chatCompletions",
        messages,
        max_tokens: MAX_TOKENS,
        temperature: 0.7,
      },
    ],
  };

  const response = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

  if (!response.ok) {
    const text = await response.text();
    throw new Error(`Vertex AI predict failed (${response.status}): ${text}`);
  }

  const data = await response.json();
  const prediction = data.predictions?.[0];
  const reply =
    prediction?.choices?.[0]?.message?.content ??
    prediction?.content ??
    prediction?.[0]?.generated_text;

  if (!reply) {
    throw new Error(`Unexpected prediction shape: ${JSON.stringify(data)}`);
  }
  return reply;
}

app.listen(PORT, () => {
  console.log(`gcloud-chat backend listening on port ${PORT}`);
});
