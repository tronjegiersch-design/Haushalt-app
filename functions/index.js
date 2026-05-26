const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const Anthropic = require("@anthropic-ai/sdk");

const anthropicKey = defineSecret("ANTHROPIC_API_KEY");

exports.generateFunnySaying = onCall(
  { secrets: [anthropicKey], region: "europe-west1" },
  async (request) => {
    const { response, taskTitle, requesterName } = request.data;

    if (!response || !taskTitle || !requesterName) {
      throw new HttpsError("invalid-argument", "Fehlende Parameter.");
    }

    const client = new Anthropic({ apiKey: anthropicKey.value() });

    const responseLabels = {
      "Mache ich": "JA – wird erledigt",
      "Mache ich nicht": "NEIN – wird nicht erledigt",
      "Mache ich vielleicht": "VIELLEICHT – mal schauen",
    };

    const choiceLabel = responseLabels[response] || response;

    const message = await client.messages.create({
      model: "claude-haiku-4-5-20251001",
      max_tokens: 200,
      messages: [
        {
          role: "user",
          content: `Du bist ein witziger Haushalts-Kommentator in einem Pärchen-App.

Aufgabe: "${taskTitle}"
Anfrager: ${requesterName}
Gewählte Antwort: ${choiceLabel}

Schreibe einen kurzen, lustigen Spruch (2-3 Sätze, max. 180 Zeichen), der:
- alle drei Optionen "Mache ich", "Mache ich nicht" und "Mache ich vielleicht" erwähnt
- die tatsächlich gewählte Option als "Gewinner" hervorhebt
- humorvoll, leicht sarkastisch und auf Deutsch ist
- auf die konkrete Aufgabe "${taskTitle}" eingeht

Antworte NUR mit dem Spruch, ohne Anführungszeichen oder Erklärung.`,
        },
      ],
    });

    const saying = message.content[0]?.text?.trim();
    if (!saying) throw new HttpsError("internal", "Keine Antwort von der KI.");

    return { saying };
  }
);
