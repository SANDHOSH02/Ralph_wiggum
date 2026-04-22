# Ralph Wiggum — Prompt File

## What to Build

Build a **fullstack Task Manager application** with the following features:

### Backend (Node.js / Express)
- REST API with CRUD endpoints for tasks
- Routes: `GET /tasks`, `POST /tasks`, `PUT /tasks/:id`, `DELETE /tasks/:id`
- In-memory data store (no database required for this demo)
- CORS enabled so the frontend can call the API
- Health-check endpoint: `GET /health`

### Frontend (Vanilla HTML / CSS / JavaScript)
- Single-page app served from `app/frontend/index.html`
- Fetch tasks from the API on page load
- Add new tasks via a form
- Mark tasks as complete / incomplete
- Delete tasks
- Clean, minimal UI with a responsive layout

### Project Layout
```
app/
  backend/
    server.js        # Express server
    package.json
  frontend/
    index.html       # All HTML + CSS + JS in one file for simplicity
```

## Constraints
- Keep it simple — no TypeScript, no bundler, no database
- Each iteration should leave the app in a runnable state
- Follow the steps in `plan.md` in order

## Done When
- `cd app/backend && node server.js` starts the API on port 3001
- Opening `app/frontend/index.html` in a browser shows a working task manager
