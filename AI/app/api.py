from fastapi import APIRouter

router = APIRouter()

@router.get("/agent/messages")
def get_messages():
    return {"messages": []}
