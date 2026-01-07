const { openai } = require('../config/openaiConfig');
const { logger } = require('../utils/logger');

// Validation endpoint to check transcript length
exports.validateTranscript = (req, res) => {
  const { transcript } = req.body;
  if (!transcript) {
    return res.status(400).json({ error: 'Transcript is required' });
  }
  
  const length = transcript.length;
  const maxRecommended = 4000;
  const maxAbsolute = 10000;
  
  const status = {
    length,
    isValid: length <= maxAbsolute,
    isRecommended: length <= maxRecommended,
    warning: length > maxRecommended ? `Transcript is ${length} characters. Recommended maximum is ${maxRecommended} for best results.` : null,
    maxRecommended,
    maxAbsolute,
    estimatedWords: Math.round(length / 6.5)
  };
  
  return res.json(status);
};

// Helper function to chunk long transcripts
const chunkTranscript = (transcript, chunkSize = 8000) => {
  const chunks = [];
  for (let i = 0; i < transcript.length; i += chunkSize) {
    chunks.push(transcript.substring(i, i + chunkSize));
  }
  return chunks;
};

// Helper to create chunks with overlap to reduce boundary artifacts
const chunkTranscriptWithOverlap = (transcript, chunkSize = 8000, overlap = 300) => {
  const chunks = [];
  let start = 0;
  while (start < transcript.length) {
    const end = Math.min(start + chunkSize, transcript.length);
    const segStart = Math.max(0, start - overlap);
    chunks.push(transcript.substring(segStart, end));
    start += chunkSize - overlap;
  }
  return chunks;
};

// Helper to correct a single transcript chunk (returns corrected text only)
const correctChunk = async (chunk) => {
  const system = 'You are a concise grammar and clarity editor. Return ONLY the corrected transcript text for the input, with proper punctuation and no additional commentary.';
  const user = `Correct this transcript segment for grammar, clarity and punctuation. Return only the corrected text and nothing else:\n\n${chunk}`;

  const completion = await openai.chat.completions.create({
    model: 'gpt-4',
    messages: [
      { role: 'system', content: system },
      { role: 'user', content: user }
    ],
    temperature: 0.0,
    max_tokens: 1200
  });

  const text = completion?.choices?.[0]?.message?.content || '';
  return text.trim();
};

// Helper function to process a single chunk
const processChunk = async (chunk, chunkIndex, totalChunks) => {
  const prompt = `Extract key points and action items from this transcript segment (part ${chunkIndex + 1} of ${totalChunks}).

CRITICAL: Return ONLY valid JSON with these fields:
{
  "key_points": ["point 1", "point 2", "point 3"],
  "action_items": ["action 1", "action 2", "action 3"]
}

Transcript segment:
${chunk}

Rules:
- key_points: main topics or decisions from this segment (as many as relevant)
- action_items: all specific actionable tasks from this segment (if any)
- Each action item must start with an action verb
- Output ONLY the JSON, nothing else`;

  const completion = await openai.chat.completions.create({
    model: 'gpt-4',
    messages: [
      { role: 'system', content: 'You extract key points and action items from transcript segments. Always return valid JSON.' },
      { role: 'user', content: prompt }
    ],
    temperature: 0.2,
    max_tokens: 800
  });

  const text = completion?.choices?.[0]?.message?.content || '';
  const first = text.indexOf('{');
  const last = text.lastIndexOf('}');
  if (first !== -1 && last !== -1) {
    return JSON.parse(text.substring(first, last + 1));
  }
  return { key_points: [], action_items: [] };
};

exports.generateSummary = async (req, res, next) => {
  try {
    if (!process.env.OPENAI_API_KEY) {
      return res.status(500).json({ error: 'Server missing OPENAI_API_KEY. Please set it in .env and restart the server.' });
    }
    const { transcript } = req.body;
    if (!transcript) {
      return res.status(400).json({ error: 'Transcript is required' });
    }
    
    const transcriptLength = transcript.length;
    logger.info(`Processing transcript of ${transcriptLength} characters`);
    
    // For long transcripts (>3,000 chars), use overlapping chunking + stitch + polish
    if (transcriptLength > 3000) {
      logger.info('Using overlapping chunking approach for long transcript');

      const CHUNK_SIZE = 8000;
      const OVERLAP = 400; // characters of overlap to reduce boundary artifacts

      // Overlapping chunks for correction, non-overlapping for extraction
      const correctionChunks = chunkTranscriptWithOverlap(transcript, CHUNK_SIZE, OVERLAP);
      const extractionChunks = chunkTranscript(transcript, CHUNK_SIZE);

      logger.info(`correctionChunks=${correctionChunks.length} extractionChunks=${extractionChunks.length}`);

      // Extract key points and action items in parallel from extraction chunks
      const chunkResults = await Promise.all(
        extractionChunks.map((chunk, index) => processChunk(chunk, index, extractionChunks.length))
      );
      const allKeyPoints = chunkResults.flatMap(r => r.key_points || []);
      const allActionItems = chunkResults.flatMap(r => r.action_items || []);

      // Correct each overlapping chunk sequentially to preserve order
      const correctedChunks = [];
      for (let i = 0; i < correctionChunks.length; i++) {
        try {
          const corrected = await correctChunk(correctionChunks[i]);
          correctedChunks.push(corrected);
          logger.info(`Corrected chunk ${i + 1}/${correctionChunks.length}`);
        } catch (e) {
          logger.warn(`Correction failed for chunk ${i + 1}: ${e?.message || e}`);
          correctedChunks.push(correctionChunks[i]);
        }
      }

      // Stitch corrected chunks and run a polishing pass to remove overlap duplicates and smooth transitions
      const stitched = correctedChunks.join('\n\n');
      let polished = stitched;
      try {
        const polishPrompt = `You will be given a concatenated corrected transcript made of multiple segments. Merge them into a single, coherent, grammatically correct transcript. Remove duplicated overlap text and smooth transitions. Return ONLY the full corrected transcript text, nothing else.\n\n${stitched}`;

        const polishCompletion = await openai.chat.completions.create({
          model: 'gpt-4',
          messages: [
            { role: 'system', content: 'You merge transcript fragments into a single clean transcript. Return only the corrected transcript.' },
            { role: 'user', content: polishPrompt }
          ],
          temperature: 0.0,
          max_tokens: 4000
        });

        polished = polishCompletion?.choices?.[0]?.message?.content?.trim() || stitched;
        logger.info('Polish pass completed');
      } catch (e) {
        logger.warn('Polish pass failed, using stitched corrected chunks');
      }

      // Generate final summary from combined key points
      const summaryPrompt = `Based on these key points from a long transcript, generate a title and concise summary.\n\nKey points:\n${allKeyPoints.slice(0, 40).join('\n- ')}\n\nCRITICAL: Return ONLY valid JSON:\n{\n  "title": "short title (5-10 words)",\n  "summary": "2-3 sentence summary"\n}`;

      const summaryCompletion = await openai.chat.completions.create({
        model: 'gpt-4',
        messages: [
          { role: 'system', content: 'Generate titles and summaries. Always return valid JSON.' },
          { role: 'user', content: summaryPrompt }
        ],
        temperature: 0.2,
        max_tokens: 800
      });

      const summaryText = summaryCompletion?.choices?.[0]?.message?.content || '{}';
      const first = summaryText.indexOf('{');
      const last = summaryText.lastIndexOf('}');
      let summaryJson = { title: 'Long Transcript Summary', summary: 'Summary of key points from transcript' };
      if (first !== -1 && last !== -1) {
        try {
          summaryJson = JSON.parse(summaryText.substring(first, last + 1));
        } catch (e) {
          logger.warn('Failed to parse summary JSON, using defaults');
        }
      }

      const topActionItems = allActionItems;

      return res.json({
        success: true,
        data: {
          title: summaryJson.title,
          original_transcript: transcript,
          corrected_transcript: polished,
          summary: summaryJson.summary,
          action_items: topActionItems.map((item, index) => ({ id: index + 1, task: item }))
        },
        metadata: {
          original_length: transcript.length,
          corrected_length: polished.length,
          chunks_processed: correctionChunks.length,
          total_action_items_found: allActionItems.length,
          action_items_count: topActionItems.length,
          model: 'gpt-4',
          processing_method: 'overlap_chunked_polish'
        },
        message: 'Long transcript processed in chunks successfully'
      });
    }
    
    // For shorter transcripts, use the original single-pass approach
    const maxTranscriptLength = 3000;
    const truncateTranscript = transcriptLength > maxTranscriptLength;
    const workingTranscript = truncateTranscript ? transcript.substring(0, maxTranscriptLength) + '... [truncated]' : transcript;
    
    const shouldCorrectFull = transcriptLength <= 1500;
    
    const prompt = shouldCorrectFull ? 
    `You will be given a transcript of spoken audio. First, correct any translation or grammar issues and return the cleaned, corrected transcript. Then, generate a short title, a concise summary paragraph, and an array of 5-6 action items.

CRITICAL INSTRUCTIONS:
- You MUST respond with ONLY valid JSON
- You MUST complete ALL four fields before ending: corrected_transcript, title, summary, action_items
- If running out of tokens, prioritize completing all fields over perfecting the corrected_transcript
- Do NOT add any text outside the JSON object

Required JSON structure (return ONLY this, nothing else):
{
  "corrected_transcript": "corrected version of the transcript",
  "title": "short descriptive title (5-10 words max)",
  "summary": "concise summary in 2-3 sentences",
  "action_items": ["action 1", "action 2", "action 3", ...]
}

Transcript:
${workingTranscript}

Rules:
- corrected_transcript: natural and grammatically correct
- title: 5-10 words, descriptive
- summary: 2-3 sentences covering key points
- action_items: extract ALL actionable items from the transcript, each specific and starting with action verb (e.g., "Call dentist", "Buy groceries"). Include as many as are relevant.
- Output ONLY the JSON, no markdown, no extra text`
    :
    `You will be given a long transcript. Generate a title, summary, and 5-6 action items. For long transcripts, provide a brief corrected excerpt (150-200 words max) instead of the full corrected text.

CRITICAL INSTRUCTIONS:
- You MUST respond with ONLY valid JSON
- You MUST complete ALL four fields: corrected_transcript, title, summary, action_items
- Keep corrected_transcript SHORT (150-200 words max) to ensure you complete all fields
- Do NOT add any text outside the JSON object

Required JSON structure (return ONLY this, nothing else):
{
  "corrected_transcript": "brief corrected excerpt (150-200 words max)",
  "title": "short descriptive title (5-10 words max)",
  "summary": "concise summary in 2-3 sentences",
  "action_items": ["action 1", "action 2", "action 3", ...]
}

Transcript${truncateTranscript ? ` (${transcriptLength} chars, showing first ${maxTranscriptLength})` : ''}:
${workingTranscript}

Rules:
- corrected_transcript: Brief excerpt (150-200 words), NOT full text
- title: 5-10 words, descriptive
- summary: 2-3 sentences covering ALL key points from entire transcript
- action_items: extract ALL actionable items from ENTIRE transcript, each starting with action verb. Include as many as are relevant and important.
- Output ONLY the JSON, no markdown, no extra text`;

    const completion = await openai.chat.completions.create({
      model: 'gpt-4',
      messages: [
        { role: 'system', content: 'You are a helpful assistant that corrects transcripts and extracts summaries with action items. You MUST always return complete, valid JSON with all four required fields: corrected_transcript, title, summary, and action_items. Extract all relevant action items from the transcript - the number should be based on the content, not a fixed limit. Prioritize completing all fields over perfecting any single field. If token limit is approaching, shorten corrected_transcript but always complete the JSON.' },
        { role: 'user', content: prompt }
      ],
      temperature: 0.2,
      max_tokens: 3000  // Increased to reduce truncation for shorter transcripts
    });
    const choices = completion?.choices || completion?.data?.choices;
    if (!choices?.length || !choices[0]?.message?.content) {
      logger.error('OpenAI summary returned unexpected payload', completion);
      return res.status(502).json({ error: 'AI summary failed: unexpected response format' });
    }
    const text = choices[0].message.content;
    let json;
    try {
      json = JSON.parse(text);
    } catch (e) {
      logger.error('Failed to parse summary JSON, attempting substring extraction');
      logger.error('Parse error:', e.message);
      logger.error('Response length:', text.length);
      logger.error('First 200 chars:', text.substring(0, 200));
      logger.error('Last 200 chars:', text.substring(Math.max(0, text.length - 200)));
      
      // Try to extract JSON from the response
      const first = text.indexOf('{');
      const last = text.lastIndexOf('}');
      if (first !== -1 && last !== -1 && last > first) {
        const sub = text.substring(first, last + 1);
        try {
          json = JSON.parse(sub);
          logger.info('Successfully extracted JSON from substring');
        } catch (e2) {
          logger.error('JSON substring parse also failed:', e2.message);
          return res.status(500).json({ 
            error: 'AI response was incomplete - transcript too long',
            details: 'The AI response was cut off before completing the JSON.',
            transcriptLength: transcript.length,
            responseLength: text.length,
            suggestion: transcriptLength > 3000 
              ? `Your transcript is ${transcriptLength} characters. Try using a transcript under 3000 characters (about 450-500 words), or break it into smaller parts.`
              : 'The transcript length seems OK, but the response was incomplete. Try again or use a shorter transcript.',
            maxRecommended: '3000 characters (about 450-500 words)',
            raw: text.substring(0, 800) + '...'
          });
        }
      } else {
        logger.error('Could not find JSON object boundaries in response');
        return res.status(500).json({ 
          error: 'AI did not return valid JSON',
          raw: text.substring(0, 500) + (text.length > 500 ? '...' : '')
        });
      }
    }

    // Validate that all required fields are present
    if (!json.corrected_transcript || !json.title || !json.summary || !json.action_items) {
      logger.error('AI response missing required fields:', Object.keys(json));
      return res.status(500).json({
        error: 'AI response incomplete',
        details: 'The AI did not return all required fields',
        received: Object.keys(json),
        required: ['corrected_transcript', 'title', 'summary', 'action_items']
      });
    }

    // Ensure action_items is an array
    if (!Array.isArray(json.action_items)) {
      logger.warn('action_items is not an array, converting');
      json.action_items = [json.action_items];
    }

    logger.info('Summary generated successfully');
    
    // Enhanced response with clear structure
    return res.json({
      success: true,
      data: {
        title: json.title,
        original_transcript: transcript,
        corrected_transcript: json.corrected_transcript,
        summary: json.summary,
        action_items: json.action_items.map((item, index) => ({
          id: index + 1,
          task: item
        }))
      },
      metadata: {
        original_length: transcript.length,
        corrected_length: json.corrected_transcript.length,
        action_items_count: json.action_items.length,
        model: 'gpt-4'
      },
      message: 'Summary generated successfully'
    });
  } catch (err) {
    if (err?.response?.status) {
      const status = err.response.status;
      const message = err.response.data?.error?.message || 'OpenAI API error';
      logger.error(`Summary error (OpenAI ${status}):`, message);
      return res.status(status).json({ error: message });
    }
    logger.error('Summary error:', err);
    return next(err);
  }
};
