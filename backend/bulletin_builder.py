import json
from datetime import datetime
from typing import Dict, Any, List

import os
from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()

client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))
MODEL = os.getenv("OPENAI_MODEL", "gpt-4.1-mini")


def build_bulletin_input(
    user_settings: Dict[str, Any],
    block_data: List[Dict[str, Any]],
    emails: List[Dict[str, Any]] = None,
    calendar_events: List[Dict[str, Any]] = None,
    weather_data: Dict[str, Any] = None,
) -> Dict[str, Any]:
    """
    user_settings example:
      {
        "name": "John",
        "timezone": "Europe/Amsterdam",
        "tone": "calm-energising",
        "hosts": [
          {"id": "host1", "name": "Alex", "role": "primary"},
          {"id": "host2", "name": "Sam", "role": "cohost"}
        ]
      }

    block_data: list of block configs stored in user_settings.blocks, e.g.:
      [
        {"id": "intro", "type": "intro", "position": 0, "enabled": True, "data": {}},
        {"id": "email", "type": "email", "position": 1, "enabled": True, "data": {...}},
        ...
      ]

    emails: list of email summaries from Gmail
    calendar_events: list of calendar events from Google Calendar
    weather_data: dict of weather information from Open-Meteo
    """

    enabled_blocks = [b for b in block_data if b.get("enabled", True)]
    enabled_blocks = sorted(enabled_blocks, key=lambda b: b.get("position", 0))

    # Enrich blocks with real data
    enriched_blocks = []
    current_time = datetime.now().isoformat()

    for b in enabled_blocks:
        block = {
            "id": b["id"],
            "type": b["type"],
            "position": b["position"],
            "data": b.get("data", {}),
            "fetched_at": current_time,  # Timestamp when data was fetched
        }

        # Add real data based on block type
        if b["type"] == "email" and emails:
            block["data"]["emails"] = emails
        elif b["type"] == "calendar" and calendar_events:
            block["data"]["events"] = calendar_events
        elif b["type"] == "weather" and weather_data:
            block["data"]["weather"] = weather_data

        enriched_blocks.append(block)

    return {
        "user": {
            "name": user_settings["name"],
            "timezone": user_settings["timezone"],
        },
        "preferences": {
            "tone": user_settings.get("tone", "neutral"),
            "hosts": user_settings.get("hosts", []),
        },
        "blocks": enriched_blocks,
        "date_iso": datetime.now().isoformat(),
    }


def generate_bulletin_script(bulletin_input: Dict[str, Any]) -> Dict[str, Any]:
    """
    Calls the OpenAI Chat Completions API and returns:
      {
        "blocks": [{"id": "...", "spoken_text": "..."}, ...],
        "script": "Full script..."
      }
    """

    prefs = bulletin_input["preferences"]
    hosts = prefs.get("hosts", [])
    host_names = [h["name"] for h in hosts]
    tone = prefs.get("tone", "neutral")

    if len(host_names) == 0:
        host_style = (
            "Use a single neutral narrator without a name prefix. "
            "Do not invent host names."
        )
    elif len(host_names) == 1:
        host_style = (
            f"Use a single host named {host_names[0]} and always prefix lines "
            f"with their name, for example: \"{host_names[0]}: Good morning...\"."
        )
    else:
        host_style = (
            f"Use two hosts named {host_names[0]} and {host_names[1]}. "
            "Alternate their lines in a light, natural dialogue, and always "
            "prefix each line with the host name."
        )

    system_instructions = (
        "You generate a spoken morning bulletin script for a podcast-like audio.\n"
        "Use the provided blocks in the exact order they are given. Do not add extra blocks.\n"
        "Only write natural spoken language that can be read aloud.\n"
        f"Tone of voice: {tone}.\n"
        f"{host_style}\n"
        "Return only valid JSON with 'blocks' and 'script'."
    )

    user_prompt = (
        "You receive structured data for a personalised morning bulletin.\n"
        "Fields:\n"
        "- user: name and timezone\n"
        "- preferences: tone of voice and list of one or two hosts\n"
        "- blocks: ordered list of blocks to include, each with id, type, data.\n\n"
        "Block types and how to handle them:\n"
        "- intro: Welcome the user by name and introduce the bulletin\n"
        "- email: Summarize recent emails from block.data.emails (if present)\n"
        "- calendar: Summarize today's events from block.data.events (if present)\n"
        "- weather: Provide weather information from block.data.weather (if present)\n"
        "- news: Summarize news from block.data\n\n"
        "Your task:\n"
        "1. For each block, write a short 'spoken_text' that is natural and conversational.\n"
        "2. When real data is present (emails, events), use it to create specific, useful summaries.\n"
        "3. If real data is missing for a block type, create a brief message to mention that there is no relevant information available.\n"
        "4. Keep the blocks in the same order.\n"
        "5. Respect the tone and host rules.\n"
        "6. Return valid JSON with this shape:\n"
        "{\n"
        "  \"blocks\": [\n"
        "    {\"id\": \"intro\", \"spoken_text\": \"...\"},\n"
        "    {\"id\": \"email\", \"spoken_text\": \"...\"}\n"
        "  ],\n"
        "  \"script\": \"Full script with all blocks concatenated in order\"\n"
        "}\n\n"
        "Here is the input data:\n"
        f"{json.dumps(bulletin_input, ensure_ascii=False)}"
    )

    # Use Chat Completions API instead of Responses
    chat_response = client.chat.completions.create(
        model=MODEL,
        response_format={"type": "json_object"},
        messages=[
            {"role": "system", "content": system_instructions},
            {"role": "user", "content": user_prompt},
        ],
        max_tokens=1500,
    )

    output_text = chat_response.choices[0].message.content
    result = json.loads(output_text)
    return result
