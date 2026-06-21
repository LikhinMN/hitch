from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(title="Test Hitch API")

class Item(BaseModel):
    name: str
    description: str | None = None
    price: float
    tax: float | None = None
    tags: list[str] = []

@app.get("/items/{item_id}", summary="Get an item")
def read_item(item_id: int):
    return {"item_id": item_id, "name": "Fake Item"}

@app.get("/search", summary="Search items")
def search_items(q: str, limit: int = 10):
    return {"q": q, "limit": limit}

@app.post("/items", summary="Create an item")
def create_item(item: Item):
    return item

@app.delete("/items/{item_id}", summary="Delete an item")
def delete_item(item_id: int):
    return {"message": "Item deleted"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
