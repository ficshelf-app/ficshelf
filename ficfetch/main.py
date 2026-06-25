from fastapi import FastAPI

app = FastAPI(title="FicFetch")

@app.get("/metadata")
async def metadata(url: str):
    return {"url": url}
