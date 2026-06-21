# Hitch

Hitch is a lightweight, modern, Postman-style HTTP API client built for the desktop using Flutter.

## Features

- **Collections & Requests:** Organize your endpoints into collections. Supports creating, renaming, duplicating, moving, and deleting requests.
- **Environments & Variables:** Manage multiple environments and use `{{variable}}` syntax in URLs, headers, and request bodies to dynamically inject values.
- **OpenAPI / Swagger Import:** Automatically generate an entire collection of requests by providing an OpenAPI/Swagger URL (e.g., `http://localhost:8000/openapi.json`). Hitch extracts endpoints, path/query parameters, and generates skeleton JSON request bodies.
- **Refresh from Spec:** Keep your collections in sync. Refresh an imported collection to fetch the latest OpenAPI spec, updating existing routes in place (preserving your body/header edits) and flagging stale endpoints.
- **Request Execution & History:** Execute requests, track history, and review past status codes, response times, and payloads.
- **Response Viewer:** Inspect responses using an interactive, collapsible JSON tree viewer or view the raw payload and headers.

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version 3.12.2 or higher)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/your-username/hitch.git
   cd hitch
   ```

2. Get dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app on your desktop (e.g., Linux, macOS, or Windows):
   ```bash
   flutter run -d linux
   ```

## Development

The project structure revolves around standard Flutter paradigms:
- `lib/models/`: Core data models like `HttpRequest`, `Collection`, and `Environment`.
- `lib/services/`: Business logic, HTTP client wrappers, OpenAPI parsing (`openapi_import_service.dart`), and local storage.
- `lib/state/`: Centralized app state management.
- `lib/widgets/`: UI components broken down into the `sidebar`, `request_builder`, and other layouts.

### Testing OpenAPI Imports

To quickly test the OpenAPI import feature, you can spin up the included minimal FastAPI server:
```bash
python3 -m venv venv
source venv/bin/activate
pip install fastapi pydantic uvicorn
python test_fastapi_server.py
```
Then, within Hitch, click the **Import from OpenAPI** button and enter `http://localhost:8000`.

## License

MIT
