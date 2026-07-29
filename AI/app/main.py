from fastapi import FastAPI

from app.api import router

app = FastAPI(title="AI Service")
app.include_router(router, prefix="/api")

@app.get("/")
def read_root():
    return {"message": "Hello from FastAPI"}
