import asyncio
import json
import random
import requests
import re
import uuid
from datetime import datetime
from typing import Optional
from urllib.parse import urlparse
from fastapi import FastAPI, Query
from fastapi.responses import StreamingResponse
from fastapi.middleware.cors import CORSMiddleware
import anthropic
from motor.motor_asyncio import AsyncIOMotorClient
from sentence_transformers import SentenceTransformer

# =====================================================
# 1. CẤU HÌNH & KHỞI TẠO
# =====================================================
app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

GOOGLE_API_KEY = "AIzaSyBBfIajnMMISVqJX3CHnf622VW6hLpHe0Q"
ANTHROPIC_API_KEY = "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"
claude_client = anthropic.Anthropic(api_key=ANTHROPIC_API_KEY)

MONGO_URI = "mongodb+srv://nggiahieu1446_db_user:k6ydB5pL1uXdxKA5@cluster0.c2euqbk.mongodb.net/"
mongo_client = AsyncIOMotorClient(MONGO_URI)
db = mongo_client["365"]
rag_collection     = db["embedding"]
saved_collection   = db["saved"]
history_collection = db["chat_history"]
trip_collection    = db["trip"]
tour_collection    = db["tour"]

print("⏳ Đang tải model embedding...")
embedder = SentenceTransformer("intfloat/multilingual-e5-base")
print("✅ Khởi tạo hoàn tất!\n")


# =====================================================
# 2. TOOL DEFINITIONS cho Claude
# =====================================================

TOOLS = [
    {
        "name": "search_places",
        "description": (
            "Tìm kiếm địa điểm du lịch, khách sạn, nhà hàng, điểm tham quan qua Google Places API. "
            "Gọi tool này khi cần lấy thông tin thực tế về địa điểm để trả lời câu hỏi. "
            "Có thể gọi nhiều lần với các query khác nhau (VD: tìm khách sạn rồi tìm nhà hàng riêng)."
        ),
        "input_schema": {
            "type": "object",
            "properties": {
                "query": {
                    "type": "string",
                    "description": "Câu truy vấn tìm kiếm bằng tiếng Việt hoặc tiếng Anh. VD: 'khách sạn 5 sao Hoàn Kiếm Hà Nội', 'nhà hàng hải sản Đà Nẵng'",
                }
            },
            "required": ["query"],
        },
    },
    {
        "name": "add_to_trip",
        "description": (
            "Thêm địa điểm vào lịch trình trip của user. "
            "Dùng khi user yêu cầu 'thêm vào trip', 'add to my trip', 'thêm vào ngày X'. "
        ),
        "input_schema": {
            "type": "object",
            "properties": {
                "trip_id": {"type": "string", "description": "ID của trip"},
                "day":     {"type": "integer", "description": "Ngày (1, 2, 3...)"},
                "place_id":{"type": "string", "description": "place_id từ Google"},
                "name":    {"type": "string", "description": "Tên địa điểm"},
                "address": {"type": "string"},
            },
            "required": ["trip_id", "name"],
        },
    }
]


# =====================================================
# 3. HÀM THỰC THI TOOLS
# =====================================================

def _photo_name_to_url(photo_name: str) -> str:
    """
    Build URL từ photo_name — không expire vì không gọi API.
    photo_name: 'places/xxx/photos/yyy'
    """
    if not photo_name:
        return ""
    return (
        f"https://places.googleapis.com/v1/{photo_name}/media"
        f"?key={GOOGLE_API_KEY}&maxWidthPx=800"
    )


def execute_search_places(query: str) -> list:
    """Gọi Google Places API và trả về danh sách place đã clean"""
    print(f"🔍 Tool search_places đang chạy với query: '{query}'")
    url = "https://places.googleapis.com/v1/places:searchText"
    payload = {"textQuery": query, "languageCode": "vi"}
    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": GOOGLE_API_KEY,
        "X-Goog-FieldMask": (
            "places.id,places.displayName,places.rating,places.userRatingCount,places.location,"
            "places.formattedAddress,places.photos,places.primaryType,places.priceLevel,"
            "places.editorialSummary,places.websiteUri,places.internationalPhoneNumber,"
            "places.currentOpeningHours,places.googleMapsUri,places.reviews"
        ),
    }

    try:
        response = requests.post(url, json=payload, headers=headers, timeout=8)
        if response.status_code != 200:
            print(f"❌ Google API lỗi: {response.status_code}")
            return []

        raw_places = response.json().get("places", [])[:5]
        clean_places = []

        for p in raw_places:
            place_id = p.get("id", "")
            name = p.get("displayName", {}).get("text", "")
            raw_address = p.get("formattedAddress", "")

            address_parts = [part.strip() for part in raw_address.split(",")]
            city = address_parts[-2] if len(address_parts) >= 2 else raw_address

            # Build photo URLs trực tiếp từ photo_name — không expire
            photo_names = [ph.get("name", "") for ph in p.get("photos", [])[:5] if ph.get("name")]
            photo_urls = [_photo_name_to_url(n) for n in photo_names if n]

            raw_type = p.get("primaryType", "Place")
            price_unit = (
                "night"
                if "hotel" in raw_type.lower()
                else (
                    "person"
                    if "restaurant" in raw_type.lower() or "cafe" in raw_type.lower()
                    else "ticket"
                )
            )

            price_level = p.get("priceLevel", "PRICE_LEVEL_UNSPECIFIED")
            if price_level == "PRICE_LEVEL_INEXPENSIVE":
                base_price = random.randint(5, 20)
            elif price_level == "PRICE_LEVEL_MODERATE":
                base_price = random.randint(30, 80)
            elif price_level == "PRICE_LEVEL_EXPENSIVE":
                base_price = random.randint(100, 250)
            elif price_level == "PRICE_LEVEL_VERY_EXPENSIVE":
                base_price = random.randint(300, 600)
            else:
                base_price = random.randint(20, 100)

            review_count = p.get("userRatingCount", 0)
            mention_count = max(2, int(review_count * 0.005))

            hours_data = p.get("currentOpeningHours", {})
            is_open = hours_data.get("openNow")
            hours_str = (
                "Đang mở cửa"
                if is_open is True
                else ("Đã đóng cửa" if is_open is False else "Đang cập nhật")
            )

            clean_places.append(
                {
                    "place_id": place_id,
                    "name": name,
                    "address": raw_address,
                    "city": city,
                    "lat": p.get("location", {}).get("latitude"),
                    "lng": p.get("location", {}).get("longitude"),
                    "rating": p.get("rating", 0.0),
                    "review_count": review_count,
                    "category": raw_type.replace("_", " ").title(),
                    "photo_urls": photo_urls,
                    "price": base_price,
                    "price_unit": price_unit,
                    "mention_count": mention_count,
                    "description": p.get("editorialSummary", {}).get("text", ""),
                    "websiteUri": p.get("websiteUri", ""),
                    "phone": p.get("internationalPhoneNumber", ""),
                    "hours": hours_str,
                    "googleMapsUri": p.get("googleMapsUri", ""),
                }
            )

        print(f"✅ search_places trả về {len(clean_places)} kết quả")
        return clean_places

    except Exception as e:
        print(f"❌ Lỗi Google API: {e}")
        return []


# =====================================================
# CONVERSATION HISTORY (MongoDB chat_history)
# =====================================================

async def load_history(conversation_id: str) -> list:
    """Load toàn bộ messages của 1 conversation từ DB"""
    doc = await history_collection.find_one({"conversation_id": conversation_id})
    if doc:
        return doc.get("messages", [])
    return []

async def save_message(conversation_id: str, role: str, content: str,
                       message_id: str = None, places: list = None, extra: dict = None):
    """Append 1 message vào conversation, kèm places nếu có"""
    msg_doc = {"role": role, "content": content}
    if message_id:
        msg_doc["message_id"] = message_id
    if places:
        msg_doc["places"] = places
    if extra:
        msg_doc.update(extra)  # lưu format, v.v.
    await history_collection.update_one(
        {"conversation_id": conversation_id},
        {
            "$push": {"messages": msg_doc},
            "$set":  {"updated_at": datetime.utcnow()},
            "$setOnInsert": {
                "conversation_id": conversation_id,
                "created_at": datetime.utcnow(),
            },
        },
        upsert=True,
    )

async def get_or_create_conversation(conversation_id: Optional[str]) -> str:
    """Trả về conversation_id hiện có hoặc tạo mới"""
    if conversation_id:
        doc = await history_collection.find_one({"conversation_id": conversation_id})
        if doc:
            return conversation_id
    # Tạo mới
    new_id = str(uuid.uuid4())
    await history_collection.insert_one({
        "conversation_id": new_id,
        "messages": [],
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
    })
    return new_id


async def get_rag_data(query: str) -> str:
    """
    Tìm kiếm dữ liệu nội bộ qua MongoDB Atlas Vector Search.
    Chiến lược 2 bước:
      1. Vector search với threshold thấp (0.60) để không bỏ sót
      2. Nếu vẫn trắng -> keyword fallback tìm theo hotel_name trong query
    """
    print("🔍 Đang tìm kiếm trong csdl nội bộ (Vector Search)...")
    try:
        query_embedding = embedder.encode(
            f"query: {query}", normalize_embeddings=True
        ).tolist()

        pipeline = [
            {
                "$vectorSearch": {
                    "index": "vector_index",
                    "path": "embedding",
                    "queryVector": query_embedding,
                    "numCandidates": 100,
                    "limit": 8,
                }
            },
            {
                "$project": {
                    "_id": 0,
                    "hotel_name": 1,
                    "chunk_type": 1,
                    "text": 1,
                    "score": {"$meta": "vectorSearchScore"},
                }
            },
        ]

        cursor = rag_collection.aggregate(pipeline)
        all_results = []
        async for doc in cursor:
            all_results.append(doc)

        # Log để debug score
        for r in all_results:
            print(f"   📊 {r.get('hotel_name')} | {r.get('chunk_type')} | score={r.get('score', 0):.3f}")

        # Threshold 0.60 - đủ để bắt được policy queries
        valid_results = [r for r in all_results if r.get("score", 0) >= 0.60]

        # Fallback: nếu vector search miss, thử keyword match theo tên khách sạn trong query
        if not valid_results:
            print("   ⚠️  Vector search miss → thử keyword fallback...")
            query_lower = query.lower()
            keyword_cursor = rag_collection.find(
                {},
                {"_id": 0, "hotel_name": 1, "chunk_type": 1, "text": 1}
            )
            async for doc in keyword_cursor:
                hotel_name = doc.get("hotel_name", "").lower()
                name_words = [w for w in hotel_name.split() if len(w) > 3]
                if any(w in query_lower for w in name_words):
                    valid_results.append(doc)
            if valid_results:
                print(f"   ✅ Keyword fallback tìm được {len(valid_results)} docs")

        if valid_results:
            context = "THÔNG TIN NỘI BỘ (HỢP ĐỒNG/CSDL 365 TRAVEL):\n"
            for r in valid_results:
                score_str = f" (score={r['score']:.2f})" if "score" in r else ""
                chunk_type = r.get("chunk_type", "")
                context += (
                    f"\n--- {r.get('hotel_name')}{score_str} [{chunk_type}] ---\n"
                    f"{r.get('text')}\n"
                )
            return context

        return "Không tìm thấy dữ liệu hợp đồng nội bộ khớp với yêu cầu."
    except Exception as e:
        print(f"❌ Lỗi RAG: {e}")
        return "Lỗi khi truy xuất dữ liệu nội bộ."


# =====================================================
# 4. SYSTEM PROMPT
# =====================================================

SYSTEM_PROMPT = """You are an AI travel expert for 365 Travel.

## LANGUAGE RULE (CRITICAL)
Always detect the language of the user's message and respond in that SAME language.
- User writes in Vietnamese → respond in Vietnamese
- User writes in English → respond in English
- User writes in Japanese → respond in Japanese
- Apply to ALL text in the `text` field of your JSON output

## TASK
When the user asks about travel destinations, you MUST:
1. Call `search_places` tool to get real data from Google (can call multiple times for different place types)
2. Base your answer on tool results — DO NOT make up places

## OUTPUT FORMAT (REQUIRED)
After getting tool results, return valid JSON:

```json
{
  "format": "GRID" or "ROW",
  "text": "Explanation in the SAME language as the user's message. Markdown allowed.",
  "place_ids": ["place_id_1", "place_id_2"]
}
```

### Choose format:
- **GRID**: General questions, itinerary suggestions, "what to do in X", "great destinations"
- **ROW**: Specific list searches, "top hotels", "best restaurants", "places by criteria"

### place_ids:
- Only include place_ids you actually mention in `text`
- Take from the `place_id` field in tool results

### Example GRID (Vietnamese user):
```json
{
  "format": "GRID",
  "text": "## Gợi ý lịch trình Hồ Hoàn Kiếm\\n\\n**Đền Ngọc Sơn** nằm trên hòn đảo giữa hồ, là điểm check-in biểu tượng.\\n\\n**Tháp Rùa** nhìn từ bờ hồ vào buổi sáng sớm rất đẹp.",
  "place_ids": ["ChIJxxx1", "ChIJxxx2"]
}
```

### Example ROW (English user):
```json
{
  "format": "ROW",
  "text": "## Top Hotels in Hoan Kiem\\n\\n**Sofitel Legend Metropole** ⭐ 4.8 - Legendary 5-star hotel with classic French architecture, prime central location.\\n\\n**Hotel de l'Opera** ⭐ 4.6 - Elegant Art Deco style, near the Opera House.",
  "place_ids": ["ChIJxxx1", "ChIJxxx2"]
}
```

## NOTES
- Return ONLY pure JSON, no text outside JSON
- `place_ids` must be an array, can be empty [] if no matching places
"""


# =====================================================
# 5. AGENTIC LOOP - Tool Use + Stream
# =====================================================

async def run_agent_and_stream(message: str, rag_data: str, history: list = [], trip_id: str = None):
    """
    Chạy agentic loop với conversation history.
    """
    all_fetched_places: dict[str, dict] = {}

    # Dựng messages với history để Claude nhớ context cuộc trò chuyện
    messages = []
    for h in history:
        role = h.get("role", "user")
        content = h.get("content", "")
        if content:
            messages.append({"role": role, "content": content})
    # Thêm message hiện tại
    messages.append({"role": "user", "content": message})
    
    # Thêm RAG context vào system nếu có
    system = SYSTEM_PROMPT
    if rag_data and "Không tìm thấy" not in rag_data:
        system += f"\n\n## DỮ LIỆU NỘI BỘ 365 TRAVEL\n{rag_data}"
    if trip_id:
        system += f"\n\n## TRIP HIỆN TẠI\nUser đang xem trip_id: {trip_id}. Khi user muốn thêm địa điểm vào lịch trình, hãy dùng tool add_to_trip với trip_id này."

    # ---- AGENTIC LOOP ----
    max_iterations = 5  # Tránh vòng lặp vô hạn
    iteration = 0

    while iteration < max_iterations:
        iteration += 1
        print(f"\n🔄 Iteration {iteration}: Gọi Claude...")

        response = await asyncio.to_thread(
            lambda: claude_client.messages.create(
                model="claude-haiku-4-5",
                max_tokens=2000,
                temperature=0.3,
                system=system,
                tools=TOOLS,
                messages=messages,
            )
        )

        print(f"   stop_reason: {response.stop_reason}")

        # Thêm response của assistant vào messages history
        messages.append({"role": "assistant", "content": response.content})

        # --- Nếu Claude dừng để gọi tool ---
        if response.stop_reason == "tool_use":
            tool_results = []

            for block in response.content:
                if block.type != "tool_use":
                    continue

                tool_name = block.name
                tool_input = block.input
                tool_use_id = block.id

                print(f"   🛠️  Tool call: {tool_name}({tool_input})")

                if tool_name == "search_places":
                    query = tool_input.get("query", "")
                    places = await asyncio.to_thread(execute_search_places, query)
                    for p in places:
                        all_fetched_places[p["place_id"]] = p
                    tool_results.append({
                        "type": "tool_result",
                        "tool_use_id": tool_use_id,
                        "content": json.dumps(places, ensure_ascii=False),
                    })

                elif tool_name == "add_to_trip":
                    trip_id  = tool_input.get("trip_id", "")
                    day      = tool_input.get("day", 1)
                    place_data = {
                        "place_id": tool_input.get("place_id", ""),
                        "name":     tool_input.get("name", ""),
                        "address":  tool_input.get("address", ""),
                    }
                    if trip_id:
                        # Thêm place vào trip trong MongoDB
                        existing = await trip_collection.find_one({"trip_id": trip_id, "days.day": day})
                        if existing:
                            await trip_collection.update_one(
                                {"trip_id": trip_id, "days.day": day},
                                {"\$push": {"days.$.places": place_data}}
                            )
                        else:
                            await trip_collection.update_one(
                                {"trip_id": trip_id},
                                {"\$push": {"days": {"day": day, "places": [place_data]}}},
                                upsert=True
                            )
                        result_msg = f"Đã thêm '{place_data['name']}' vào Day {day} của trip."
                    else:
                        result_msg = "Không tìm thấy trip_id."
                    tool_results.append({
                        "type": "tool_result",
                        "tool_use_id": tool_use_id,
                        "content": result_msg,
                    })

                else:
                    tool_results.append(
                        {
                            "type": "tool_result",
                            "tool_use_id": tool_use_id,
                            "content": json.dumps({"error": f"Unknown tool: {tool_name}"}),
                        }
                    )

            # Gửi kết quả tool lại cho Claude
            messages.append({"role": "user", "content": tool_results})
            continue  # Tiếp tục vòng lặp

        # --- Claude trả về kết quả cuối ---
        if response.stop_reason == "end_turn":
            # Lấy text response từ blocks
            final_text = ""
            for block in response.content:
                if hasattr(block, "text"):
                    final_text += block.text

            print(f"   📝 Final response ({len(final_text)} chars)")
            yield final_text, all_fetched_places
            return

        # Trường hợp khác (max_tokens, etc.)
        print(f"⚠️ Unexpected stop_reason: {response.stop_reason}")
        yield '{"format":"GRID","text":"Xin lỗi, đã có lỗi xảy ra. Vui lòng thử lại.","place_ids":[]}', {}
        return

    # Hết max iterations
    yield '{"format":"GRID","text":"Xin lỗi, tôi không thể xử lý yêu cầu này lúc này.","place_ids":[]}', {}


# =====================================================
# 6. ENDPOINTS API
# =====================================================

@app.post("/api/chat/stream")
async def chat_stream(body: dict):
    message         = body.get("message", "")
    conversation_id = body.get("conversation_id")  # None = tạo conversation mới

    # Đảm bảo có conversation_id hợp lệ
    conversation_id = await get_or_create_conversation(conversation_id)

    # Load history từ DB + lấy RAG song song
    history, rag_data = await asyncio.gather(
        load_history(conversation_id),
        get_rag_data(message),
    )

    # Lưu user message vào DB ngay
    await save_message(conversation_id, "user", message)

    # Auto-title nếu đây là message đầu tiên và title vẫn là default
    hist_check = await history_collection.find_one({"conversation_id": conversation_id})
    if hist_check:
        msgs = hist_check.get("messages", [])
        cur_title = hist_check.get("title", "")
        if len(msgs) == 1 or cur_title in ("", "New Chat"):
            asyncio.create_task(auto_title_conversation(conversation_id, message))

    async def event_generator():
        full_response_text = ""
        try:
            async for final_text, all_places in run_agent_and_stream(message, rag_data, history, trip_id=body.get("trip_id")):
                
                # --- Parse JSON response từ LLM ---
                try:
                    # Xóa markdown code block nếu có
                    clean_text = final_text.strip()
                    clean_text = re.sub(r"^```json\s*", "", clean_text)
                    clean_text = re.sub(r"\s*```$", "", clean_text)
                    
                    parsed = json.loads(clean_text)
                    
                    layout_format = parsed.get("format", "GRID")
                    text_content  = parsed.get("text", "")
                    place_ids     = parsed.get("place_ids", [])

                except (json.JSONDecodeError, Exception) as e:
                    print(f"⚠️ Không parse được JSON: {e}")
                    # Fallback: stream nguyên text
                    layout_format = "GRID"
                    text_content  = final_text
                    place_ids     = []

                # --- 1. Stream format event (Flutter cần biết layout trước) ---
                yield f"event: format\ndata: {json.dumps({'format': layout_format}, ensure_ascii=False)}\n\n"
                await asyncio.sleep(0.01)

                # --- 2. Stream text từng chunk (giả lập streaming) ---
                chunk_size = 30
                for i in range(0, len(text_content), chunk_size):
                    chunk = text_content[i : i + chunk_size]
                    yield f"event: text\ndata: {json.dumps({'text': chunk}, ensure_ascii=False)}\n\n"
                    await asyncio.sleep(0.02)

                # --- 3. Gửi place events CHỈ cho những place_id được nhắc đến ---
                print(f"🎯 Gửi {len(place_ids)} place events: {place_ids}")
                for pid in place_ids:
                    if pid in all_places:
                        place = all_places[pid]
                        yield f"event: place\ndata: {json.dumps(place, ensure_ascii=False)}\n\n"
                        await asyncio.sleep(0.05)
                    else:
                        print(f"⚠️ place_id '{pid}' không có trong fetched places")

                # --- 4. Lưu assistant response + places vào DB ---
                full_response_text = text_content
                # Lấy place data của những place_ids được nhắc đến
                saved_places = [all_places[pid] for pid in place_ids if pid in all_places]
                msg_id = str(uuid.uuid4())
                await save_message(
                    conversation_id, "assistant", text_content,
                    message_id=msg_id,
                    places=saved_places,
                    extra={"format": layout_format},
                )

                # --- 5. Gửi conversation_id + message_id về Flutter ---
                yield f"event: meta\ndata: {json.dumps({'conversation_id': conversation_id, 'message_id': msg_id})}\n\n"

                # --- 6. Signal kết thúc ---
                yield f"event: done\ndata: {json.dumps({'done': True})}\n\n"

        except Exception as e:
            print(f"❌ Error in stream: {e}")
            yield f"event: error\ndata: {json.dumps({'text': str(e)})}\n\n"

    return StreamingResponse(event_generator(), media_type="text/event-stream")


@app.post("/api/conversations")
async def create_conversation():
    """Tạo conversation mới, trả về conversation_id"""
    new_id = str(uuid.uuid4())
    await history_collection.insert_one({
        "conversation_id": new_id,
        "messages": [],
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
    })
    return {"conversation_id": new_id}

@app.get("/api/conversations/{conversation_id}")
async def get_conversation(conversation_id: str, limit: int = 20, skip: int = 0):
    """
    Load lịch sử conversation có pagination.
    Mặc định lấy 20 messages cuối — cuộn lên mới load thêm.
    """
    doc = await history_collection.find_one({"conversation_id": conversation_id})
    if not doc:
        return {"conversation_id": conversation_id, "messages": [], "total": 0}

    all_messages = doc.get("messages", [])
    total = len(all_messages)

    # Lấy messages cuối cùng trước (mới nhất)
    # skip=0, limit=20 → 20 messages cuối
    if skip == 0:
        messages = all_messages[-limit:] if len(all_messages) > limit else all_messages
    else:
        # Load thêm khi cuộn lên
        end = max(0, total - skip)
        start = max(0, end - limit)
        messages = all_messages[start:end]

    return {
        "conversation_id": conversation_id,
        "messages": messages,
        "total": total,
        "has_more": total > skip + limit,
        "trip_id": doc.get("trip_id", ""),  # trả về trip đã gắn vào conversation
    }

# =====================================================
# PLACES PHOTO — lấy ảnh theo place_id hoặc tên destination
# =====================================================

_place_photo_cache: dict = {}

@app.get("/api/places/photo/{place_id}")
async def get_place_photo(place_id: str):
    """
    Lấy photo URL mới nhất cho 1 place_id.
    Không lưu URL trong DB — gọi endpoint này mỗi khi cần ảnh để luôn fresh.
    Cache 1 giờ trong memory tránh spam Google API.

    Dùng OLD Places Details API trước vì place_id từ autocomplete
    là old format (ChIJ...) — tương thích tốt hơn.
    """
    import time
    if place_id in _place_photo_cache:
        cached_time, cached_url = _place_photo_cache[place_id]
        if time.time() - cached_time < 3600:
            return {"photo_url": cached_url}

    photo_url = ""
    try:
        # Thử OLD Places Details API trước
        old_resp = await asyncio.to_thread(
            lambda: requests.get(
                "https://maps.googleapis.com/maps/api/place/details/json",
                params={
                    "place_id": place_id,
                    "fields": "photos",
                    "key": GOOGLE_API_KEY,
                },
                timeout=5,
            )
        )
        old_data = old_resp.json()
        old_photos = old_data.get("result", {}).get("photos", [])
        if old_photos:
            photo_ref = old_photos[0].get("photo_reference", "")
            if photo_ref:
                # Build URL từ photo_reference — refresh mỗi lần gọi
                photo_url = (
                    f"https://maps.googleapis.com/maps/api/place/photo"
                    f"?maxwidth=800&photo_reference={photo_ref}&key={GOOGLE_API_KEY}"
                )

        # Fallback: New Places API v1
        if not photo_url:
            new_resp = await asyncio.to_thread(
                lambda: requests.get(
                    f"https://places.googleapis.com/v1/places/{place_id}",
                    headers={
                        "X-Goog-Api-Key": GOOGLE_API_KEY,
                        "X-Goog-FieldMask": "photos",
                    },
                    timeout=5,
                )
            )
            new_photos = new_resp.json().get("photos", [])
            if new_photos:
                photo_url = _photo_name_to_url(new_photos[0].get("name", ""))

    except Exception as e:
        print(f"❌ get_place_photo error: {e}")

    _place_photo_cache[place_id] = (time.time(), photo_url)
    return {"photo_url": photo_url}

@app.get("/api/places/destination-photo")
async def get_destination_photo(q: str):
    """
    Lấy ảnh destination theo tên — dùng khi không có place_id.
    VD: user gõ 'Hà Nội' mà không chọn từ dropdown.
    """
    if not q.strip():
        return {"photo_url": ""}
    import time
    cache_key = f"dest:{q.lower().strip()}"
    if cache_key in _place_photo_cache:
        cached_time, cached_url = _place_photo_cache[cache_key]
        if time.time() - cached_time < 3600:
            return {"photo_url": cached_url}
    try:
        places = await asyncio.to_thread(execute_search_places, q)
        url = ""
        if places:
            photo_urls = places[0].get("photo_urls", [])
            url = photo_urls[0] if photo_urls else ""
        _place_photo_cache[cache_key] = (time.time(), url)
        return {"photo_url": url}
    except Exception as e:
        print(f"❌ get_destination_photo error: {e}")
        return {"photo_url": ""}

# =====================================================
# PLACES AUTOCOMPLETE
# =====================================================

# Cache autocomplete — tránh gọi lại API với cùng query
_autocomplete_cache: dict = {}

@app.get("/api/places/autocomplete")
async def places_autocomplete(q: str):
    """
    Search suggestion cho destination.
    Tối ưu:
    - Cache kết quả theo query (TTL 10 phút)
    - Dùng Places API v1 searchText (1 call duy nhất, có ảnh luôn)
    - Không gọi Place Details riêng
    """
    q = q.strip()
    if len(q) < 2:
        return []

    # Check cache
    cache_key = q.lower()
    if cache_key in _autocomplete_cache:
        cached_time, cached_data = _autocomplete_cache[cache_key]
        import time
        if time.time() - cached_time < 600:  # 10 phút
            print(f"✅ Autocomplete cache hit: '{q}'")
            return cached_data

    # Dùng Autocomplete API cũ với types=(regions) — hỗ trợ city/district/province
    # Dùng Old Autocomplete API với types=(regions) để filter city/district level
    auto_url = "https://maps.googleapis.com/maps/api/place/autocomplete/json"
    auto_params = {
        "input": q,
        "key": GOOGLE_API_KEY,
        "language": "vi",
        "types": "(regions)",  # city, district, province, country
    }

    try:
        auto_resp = await asyncio.to_thread(
            lambda: requests.get(auto_url, params=auto_params, timeout=5)
        )
        all_predictions = auto_resp.json().get("predictions", [])

        # Chỉ giữ địa điểm cấp quận/huyện trở lên
        # types của mỗi prediction chứa: locality, administrative_area_level_1/2/3, country, ...
        ALLOWED_TYPES = {
            "locality",                   # thành phố, thị xã
            "administrative_area_level_1", # tỉnh/thành
            "administrative_area_level_2", # quận/huyện
            "administrative_area_level_3", # phường/xã (tùy bật)
            "country",                    # quốc gia
            "sublocality_level_1",        # quận ở một số nước
        }
        predictions = [
            p for p in all_predictions
            if any(t in ALLOWED_TYPES for t in p.get("types", []))
        ][:6]

        print(f"🔍 Autocomplete '{q}': {len(predictions)}/{len(all_predictions)} predictions (filtered)")

        if not predictions:
            return []

        # Lấy ảnh cho từng place_id song song dùng Places API v1
        async def _get_photo_for_place(place_id):
            if not place_id:
                return ""
            try:
                detail_resp = await asyncio.to_thread(
                    lambda: requests.get(
                        f"https://places.googleapis.com/v1/places/{place_id}",
                        headers={"X-Goog-Api-Key": GOOGLE_API_KEY,
                                 "X-Goog-FieldMask": "photos"},
                        timeout=3,
                    )
                )
                photos = detail_resp.json().get("photos", [])
                if photos:
                    return _photo_name_to_url(photos[0].get("name", ""))
            except Exception:
                pass
            return ""

        place_ids = [p.get("place_id", "") for p in predictions]
        photos = await asyncio.gather(*[_get_photo_for_place(pid) for pid in place_ids])

        results = []
        for pred, photo_url in zip(predictions, photos):
            results.append({
                "place_id": pred.get("place_id", ""),
                "name": pred.get("structured_formatting", {}).get("main_text", "")
                         or pred.get("description", ""),
                "description": pred.get("description", ""),
                "photo_url": photo_url,
            })

        import time
        _autocomplete_cache[cache_key] = (time.time(), results)
        if len(_autocomplete_cache) > 200:
            oldest = min(_autocomplete_cache, key=lambda k: _autocomplete_cache[k][0])
            del _autocomplete_cache[oldest]

        return results

    except Exception as e:
        print(f"Autocomplete error: {e}")
        return []






@app.get("/api/saved")
async def get_saved_places(category: str = None):
    """Lấy danh sách địa điểm đã lưu, lọc theo category nếu có"""
    query = {}
    if category:
        query["category"] = {"$regex": category, "$options": "i"}
    places = []
    async for doc in saved_collection.find(query, {"_id": 0}).sort("saved_at", -1):
        places.append(doc)
    return places

@app.post("/api/saved")
async def save_place(data: dict):
    """Lưu hoặc cập nhật địa điểm yêu thích"""
    place_id = data.get("place_id")
    if not place_id:
        return {"error": "Thiếu place_id"}
    data["saved_at"] = datetime.utcnow().isoformat()
    await saved_collection.update_one(
        {"place_id": place_id},
        {"$set": data},
        upsert=True,
    )
    return {"status": "success"}

@app.delete("/api/saved/{place_id}")
async def delete_saved_place(place_id: str):
    await saved_collection.delete_one({"place_id": place_id})
    return {"status": "ok"}

@app.post("/saved")
async def save_place_legacy(data: dict):
    """Legacy endpoint — giữ backward compat"""
    return await save_place(data)


# =====================================================
# PLACES SEARCH (dùng cho Add to Trip dialog)
# =====================================================

@app.post("/api/places/search")
async def search_places_endpoint(body: dict):
    """Search places cho Add to Trip dialog"""
    query = body.get("query", "")
    if not query:
        return []
    places = await asyncio.to_thread(execute_search_places, query)
    return places

# =====================================================
# TRIP ENDPOINTS
# =====================================================

@app.post("/api/trips")
async def create_trip(data: dict):
    trip_id = str(uuid.uuid4())

    # Tính num_days từ dates string "Jan 10 - Jan 15" → 5 ngày
    dates_str = data.get("dates", "")
    num_days = data.get("num_days", 1)
    if not num_days and dates_str and " - " in dates_str:
        try:
            from datetime import datetime as dt
            parts = dates_str.split(" - ")
            months = {"Jan":1,"Feb":2,"Mar":3,"Apr":4,"May":5,"Jun":6,
                      "Jul":7,"Aug":8,"Sep":9,"Oct":10,"Nov":11,"Dec":12}
            def parse_date(s):
                p = s.strip().split()
                return dt(2025, months.get(p[0], 1), int(p[1]))
            d1 = parse_date(parts[0])
            d2 = parse_date(parts[1])
            num_days = max(1, (d2 - d1).days + 1)
        except Exception:
            num_days = 1

    trip = {
        "trip_id": trip_id,
        "title": data.get("title", "New Trip"),
        "destination": data.get("destination", ""),
        "dates": dates_str,
        "num_days": num_days,
        "companions": data.get("companions", "Solo"),
        "budget": data.get("budget", "Medium"),
        "currency": data.get("currency", "VND"),
        "image_url": data.get("image_url", ""),
        "days": [],
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
    }
    await trip_collection.insert_one(trip)
    trip.pop("_id", None)
    return trip

@app.get("/api/trips")
async def get_trips():
    trips = []
    async for t in trip_collection.find({}, {"_id": 0}).sort("created_at", -1):
        trips.append(t)
    return trips

@app.get("/api/trips/{trip_id}")
async def get_trip(trip_id: str):
    t = await trip_collection.find_one({"trip_id": trip_id}, {"_id": 0})
    if not t:
        return {"error": "Trip not found"}
    return t

@app.get("/api/trips/{trip_id}/chats")
async def get_trip_chats(trip_id: str):
    """Lấy danh sách conversations đã được gắn (move) vào trip này"""
    convs = []
    async for doc in history_collection.find(
        {"trip_id": trip_id},
        {"_id": 0, "conversation_id": 1, "title": 1, "updated_at": 1}
    ).sort("updated_at", -1):
        convs.append(doc)
    return convs

@app.patch("/api/trips/{trip_id}")
async def update_trip(trip_id: str, data: dict):
    data["updated_at"] = datetime.utcnow()
    await trip_collection.update_one(
        {"trip_id": trip_id}, {"$set": data}
    )
    return {"status": "ok"}

@app.delete("/api/trips/{trip_id}")
async def delete_trip(trip_id: str):
    await trip_collection.delete_one({"trip_id": trip_id})
    return {"status": "ok"}

@app.post("/api/trips/{trip_id}/days/{day}/places")
async def add_place_to_trip(trip_id: str, day: int, data: dict):
    """Thêm place vào 1 ngày của trip"""
    await trip_collection.update_one(
        {"trip_id": trip_id, "days.day": day},
        {"$push": {"days.$.places": data}},
    )
    # Nếu day chưa tồn tại, tạo mới
    result = await trip_collection.find_one({"trip_id": trip_id, "days.day": day})
    if not result:
        await trip_collection.update_one(
            {"trip_id": trip_id},
            {"$push": {"days": {"day": day, "places": [data]}}},
        )
    return {"status": "ok"}

# =====================================================
# CONVERSATION LIST ENDPOINTS
# =====================================================

@app.get("/api/conversations")
async def list_conversations():
    """Lấy danh sách conversations (cho sidebar), bao gồm trip_id"""
    convs = []
    async for doc in history_collection.find(
        {}, {"_id": 0, "conversation_id": 1, "title": 1, "updated_at": 1, "trip_id": 1}
    ).sort("updated_at", -1).limit(50):
        convs.append(doc)
    return convs

@app.post("/api/conversations")
async def create_conversation_endpoint():
    """Tạo conversation rỗng mới, trả về conversation_id"""
    new_id = str(uuid.uuid4())
    await history_collection.insert_one({
        "conversation_id": new_id,
        "title": "New Chat",
        "messages": [],
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
    })
    return {"conversation_id": new_id}

@app.patch("/api/conversations/{conversation_id}")
async def update_conversation(conversation_id: str, data: dict):
    """Rename conversation và/hoặc gắn trip_id"""
    update: dict = {"updated_at": datetime.utcnow()}
    if "title" in data and data["title"]:
        update["title"] = data["title"]
    if "trip_id" in data:
        update["trip_id"] = data["trip_id"]
    await history_collection.update_one(
        {"conversation_id": conversation_id},
        {"$set": update},
    )
    return {"status": "ok"}

@app.delete("/api/conversations/{conversation_id}")
async def delete_conversation(conversation_id: str):
    await history_collection.delete_one({"conversation_id": conversation_id})
    return {"status": "ok"}

# =====================================================
# AUTO-TITLE: Đặt tên conversation từ message đầu tiên
# =====================================================

async def auto_title_conversation(conversation_id: str, first_message: str):
    """Dùng Claude để tóm tắt tên ngắn cho conversation"""
    try:
        resp = await asyncio.to_thread(
            lambda: claude_client.messages.create(
                model="claude-haiku-4-5",
                max_tokens=20,
                messages=[{
                    "role": "user",
                    "content": f"Summarize this in 3-5 words, return only the title, no explanation: {first_message}"
                }]
            )
        )
        title = resp.content[0].text.strip().strip('"').strip("'")
        if title:
            await history_collection.update_one(
                {"conversation_id": conversation_id},
                {"$set": {"title": title}},
            )
    except Exception as e:
        print(f"Auto-title error: {e}")

# =====================================================
# TOUR ENDPOINTS
# =====================================================

@app.get("/api/tours")
async def get_tours():
    """Lấy danh sách tất cả tour"""
    tours = []
    async for t in tour_collection.find({}, {"_id": 0}).sort("title", 1):
        tours.append(t)
    return tours

@app.get("/api/tours/{tour_id}")
async def get_tour(tour_id: str):
    """Lấy chi tiết 1 tour"""
    t = await tour_collection.find_one({"tour_id": tour_id}, {"_id": 0})
    if not t:
        return {"error": "Tour not found"}
    return t

@app.get("/api/image-proxy")
async def image_proxy(url: str = Query(..., description="Remote image URL to proxy")):
    """Proxy ảnh remote qua backend để Flutter Web tải ổn định hơn."""
    parsed = urlparse(url)
    if parsed.scheme not in {"http", "https"} or not parsed.netloc.endswith("365caretravel.com"):
        return {"error": "Unsupported image URL"}

    try:
        response = requests.get(url, stream=True, timeout=15)
        response.raise_for_status()
    except Exception:
        return {"error": "Failed to fetch image"}

    media_type = response.headers.get("content-type", "image/jpeg")

    def stream_image():
        for chunk in response.iter_content(chunk_size=8192):
            if chunk:
                yield chunk

    return StreamingResponse(stream_image(), media_type=media_type)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)