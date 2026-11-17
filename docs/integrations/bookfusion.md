# BookFusion Integration Spec

Documentation for FicShelf's integration with the BookFusion Calibre API, implemented in [`BookFusionService`](../../lib/services/bookfusion_service.dart).

## API Overview

- **Base URL:** `https://www.bookfusion.com/calibre-api/v1`
- **Authentication:** `Authorization: Basic base64("<api_key>:")` (API key as username, empty password), plus a `User-Agent` header.
- **Reference Implementation:** [BookFusion Calibre Plugin](https://github.com/BookFusion/calibre-plugin) (`upload_worker.py`, `api.py`).

## Digest Algorithm

Before querying or uploading, calculate the BookFusion file digest:
1. Encode byte length as UTF-8 string.
2. Concatenate: `<length_bytes>` + `\0` (single null byte) + `<epub_raw_bytes>`.
3. Compute SHA-256 of the concatenated payload:
   ```dart
   final prefix = utf8.encode(bytes.length.toString());
   final combined = Uint8List(prefix.length + 1 + bytes.length)
     ..setRange(0, prefix.length, prefix)
     ..[prefix.length] = 0
     ..setRange(prefix.length + 1, prefix.length + 1 + bytes.length, bytes);
   return sha256.convert(combined).toString();
   ```

## Upload Lifecycle

### 1. Duplicate / Existence Check
- **Endpoint:** `GET /uploads/{digest}`
- **Responses:**
  - `200 OK`: File already exists in user's library. Response body: `{"id": 12345, ...}`.
  - `404 Not Found` or `500 Internal Server Error`: File does not exist yet. Proceed with upload.

### 2. Upload Initialization
- **Endpoint:** `POST /uploads/init`
- **Body:** Multipart form data containing:
  - `filename`: `<string>`
  - `digest`: `<sha256_hash>`
- **Expected Status:** **`201 Created`** (or `200 OK`).
  > [!IMPORTANT]
  > BookFusion returns `201 Created` when creating an upload resource. Do not strictly check `statusCode == 200`. Check `statusCode >= 200 && statusCode < 300`.
- **Response Payload:**
  ```json
  {
    "url": "https://storage.bookfusion.com/...",
    "params": {
      "key": "uploads/.../file.epub",
      "policy": "...",
      "x-amz-signature": "..."
    }
  }
  ```

### 3. Binary Storage Upload
- **Endpoint:** `POST {url}` (presigned storage URL from step 2).
- **Body:** Multipart form data.
  - All entries in `params` must be added as form fields *first*.
  - The book binary must be added as `file` field with content type `application/epub+zip`.
- **Latency Optimization:**
  - Must specify explicit `contentLength` on the multipart request (`_MultipartFormDataRequest.contentLength`). Without `contentLength`, the HTTP client falls back to chunked transfer encoding, creating unnecessary network delay.
- **Expected Status:** `200 OK` or `204 No Content`.

### 4. Finalize Upload
- **Endpoint:** `POST /uploads/finalize`
- **Body:** Multipart form data containing:
  - `key`: `<storage_key_from_init_params>`
  - `digest`: `<sha256_hash>`
  - `metadata[title]`: fic title
  - `metadata[summary]`: fic description (empty string when absent)
  - `metadata[author_list][]`: fic author
  - `metadata[tag_list][]`: one field per tag
  - `metadata[cover]`: optional file part (`cover.png`, `image/png`)
- **Expected Status:** **`200 OK`** or **`201 Created`**.

### 5. Update Existing Fic Metadata
- **Endpoint:** `PUT /uploads/{id}`
- **Body:** Multipart form data with the same `metadata[...]` fields as step 4. `key` and `digest` are omitted.
- **Expected Status:** **`200 OK`** or **`201 Created`**.
