"""
Chạy 1 lần để insert tour data vào MongoDB collection "tour".
python insert_tours.py
"""
import json
import uuid
from pymongo import MongoClient

MONGO_URI = "mongodb+srv://nggiahieu1446_db_user:k6ydB5pL1uXdxKA5@cluster0.c2euqbk.mongodb.net/"
client = MongoClient(MONGO_URI)
db = client["365"]
trip_collection = db["trip"]
tour_collection = db["tour"]

with open("all_tours_scraped.json", "r", encoding="utf-8") as f:
    tours = json.load(f)

docs = []
for t in tours:
    itinerary = t.get("itinerary", [])
    docs.append({
        "tour_id": str(uuid.uuid4()),
        "title": t.get("title", ""),
        "duration": t.get("duration", f"{len(itinerary)} days" if itinerary else ""),
        "location": t.get("location", ""),
        "link": t.get("link", ""),
        "price": t.get("price", "Liên hệ"),
        "itinerary": itinerary,
        "included": t.get("included", []),
        "excluded": t.get("excluded", []),
        "image_url": (t.get("image_urls") or [""])[0],
    })

trip_collection.delete_many({})
tour_collection.delete_many({})
result = tour_collection.insert_many(docs)
print(f"✅ Deleted all docs in collection 'trip'")
print(f"✅ Inserted {len(result.inserted_ids)} tours into MongoDB")
client.close()