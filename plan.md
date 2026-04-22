# Ralph Wiggum — Development Plan

This file is the living plan that drives the iterative Claude Code loop.
`ralph.sh` reads this file and feeds each unchecked step to Claude Code as a task.
When Claude finishes a step it marks it `[x]` and moves to the next one.

---

## Iteration Checklist

- [x] **Step 1 — Project scaffolding**
  Create `app/backend/package.json` and `app/frontend/` directory structure.

- [x] **Step 2 — Express server skeleton**
  Create `app/backend/server.js` with a basic Express app, CORS, JSON body parser,
  and a `GET /health` endpoint that returns `{ status: "ok" }`.

- [x] **Step 3 — In-memory task store**
  Add a `tasks` array to `server.js` with a counter for IDs.
  Implement `GET /tasks` and `POST /tasks`.

- [x] **Step 4 — Full CRUD**
  Implement `PUT /tasks/:id` (toggle complete) and `DELETE /tasks/:id`.

- [x] **Step 5 — Frontend scaffold**
  Create `app/frontend/index.html` with semantic HTML, a minimal CSS reset,
  and a `<ul id="task-list">` placeholder.

- [x] **Step 6 — Frontend logic**
  Add `<script>` block that fetches tasks on load, renders them, and wires up
  the Add / Complete / Delete buttons.

- [x] **Step 7 — Polish & README**
  Add inline styles for completed tasks (strikethrough + grey), a loading
  spinner, and update `README.md` with run instructions.

---

## How Ralph Wiggum Uses This File

1. `ralph.sh` scans for the first `- [ ]` line.
2. It extracts the step title and description.
3. It calls `claude` (Claude Code CLI) with the task as a prompt.
4. After Claude finishes, it replaces `- [ ]` with `- [x]` in this file.
5. It loops until all steps are checked or the `--max-iterations` limit is hit.

---

## Adding New Steps

Append new `- [ ]` items below the existing list at any time.
`ralph.sh` will pick them up on the next run.
