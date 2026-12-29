# blood-todo

[![test](https://github.com/kwe/blood-todo/actions/workflows/test.yml/badge.svg)](https://github.com/kwe/blood-todo/actions/workflows/test.yml)

A small todo list written in [Blood](https://github.com/anomalyco/blood), with five ways in that share one SQLite database:

- **CLI:** `todo add buy milk`, `todo done 1`, `todo list -a`
- **Full-screen terminal view:** plain `todo` in a terminal (or `todo ui`)
- **Desktop window:** `todo gui`, on macOS
- **JSON API:** `todo serve`, on `127.0.0.1:8080`
- **Web page:** served by `todo serve` at <http://127.0.0.1:8080/>

> [!WARNING]
> Blood is pre-alpha, and so is this app. The server has no login: any program on your machine can use it. It only listens on `127.0.0.1` and refuses requests from other websites, but don't expose it to a network without adding authentication and HTTPS in front.

## Build

You need Blood 0.0.25 (see its [install instructions](https://github.com/anomalyco/blood#get-started)) and Clang 16 or newer. The binary includes the desktop window, so building it needs the [`ui` package requirements](https://github.com/anomalyco/blood/tree/main/pkg/ui#add-it-to-a-project) even if you only use the CLI: Xcode Command Line Tools 16.3 or newer on macOS, and the listed native libraries on Linux.

```sh
blood test                 # run the tests
blood build -o bin/todo    # build the binary
bin/todo --help
```

`blood run -- <args>` runs it from source without building first.

## Commands

| Command | Does |
|---|---|
| `todo` | Opens the full-screen view in a terminal; prints the list when piped |
| `todo add <text>` | Adds a task |
| `todo list [-a]` | Lists open tasks (`-a` includes done ones) |
| `todo done <id>...` / `todo undo <id>...` | Marks tasks done or not done |
| `todo rm <id>...` | Deletes tasks |
| `todo clear` | Deletes every done task |
| `todo ui` | Opens the full-screen view |
| `todo gui` | Opens the desktop window |
| `todo serve [-p PORT]` | Serves the JSON API and web page (Ctrl-C stops) |

Task ids never change, so deleting a task doesn't renumber the rest.

## Desktop app

`todo gui` opens a window for adding, checking off and deleting tasks. It re-reads the database every second, so changes made by the CLI, the full-screen view or the server show up while it is open.

To get a double-clickable app:

```sh
scripts/make-app.sh        # builds build/Todo.app
open build/Todo.app
```

`scripts/make-app.sh` runs only on macOS. The app is unsigned, so it is for this Mac; another Mac will refuse to open a copy until you allow it in System Settings. The app uses `~/.todos.db`, because apps opened from Finder don't see your shell's `$TODO_DB`.

## Full-screen view keys

| Key | Does |
|---|---|
| `↑`/`↓`, `j`/`k`, PgUp/PgDn, `g`/`G` | Move (the mouse wheel and clicks work too) |
| `space`, `Enter`, `x` | Mark done or not done |
| `a` | Add a task (Enter saves, Esc cancels) |
| `e` | Edit the selected task |
| `d`, Delete | Delete; `u` brings it back |
| `J` / `K` | Move the task down or up |
| `c` / `h` | Clear done tasks / hide or show them |
| `q`, Esc, Ctrl-C | Quit |

## API

| Request | Does | Answers |
|---|---|---|
| `GET /todos` | Every task | `200` with a JSON array |
| `POST /todos` `{"text": "..."}` | Adds a task | `201` with the task |
| `GET /todos/{id}` | One task | `200`, or `404` |
| `PATCH /todos/{id}` `{"text": "...", "done": true}` | Changes either field | `200` with the task |
| `DELETE /todos/{id}` | Deletes a task | `204` |
| `POST /todos/clear-done` | Deletes every done task | `200` `{"removed": N}` |

Empty text or a body that isn't the expected JSON gets `422`; a database that cannot be read or written gets `500`, and one that was moved or deleted gets `503`.

## Data

Tasks are stored in a SQLite database: `$TODO_DB` if set. If it isn't but `$TODO_FILE` is, the database is next to that file, with `.db` in place of `.json` (or added to the name when it doesn't end in `.json`). Otherwise it is `~/.todos.db` (`todos.db` in the current directory when there is no `$HOME`). Each change is one write transaction, so two programs changing the list at once don't lose each other's edits. A file that isn't a database is reported and left as it was. The folder for the database has to exist already. If the database is moved or deleted while `todo ui` or `todo serve` is running, they stop saving and say so. Restart them.

While a `todo` program has the database open, SQLite keeps two more files next to it, `todos.db-wal` and `todos.db-shm` (named after the database). The last program to close removes them. Don't delete or separate them while they exist, because the `-wal` file can hold changes that aren't in the database file yet. A third file, `.todos.db.lock`, is how `todo` programs take turns writing. It is empty and stays; leave it there while any of them is running. A third file, `.todos.db.lock`, is how `todo` programs take turns writing. It is empty and stays; leave it there while any of them is running. The same applies to copying: copy the database when no `todo` is running.

### Upgrading from the JSON file

Earlier versions kept the list in `$TODO_FILE`, or `~/.todos.json`. The first run that creates a database imports that file, and says so on stderr. The file is never changed or deleted, and it is never imported again, even if you empty the list. If it can't be imported (it can't be read, two tasks share an id, or an id is larger than 9007199254740991), nothing is created until you fix or move it.

If you use `$TODO_FILE` to keep separate lists, each one gets its own database next to it: `work.json` is imported into `work.db`.

## Layout

| File | Holds |
|---|---|
| `list.blood` | Tasks and the operations on them |
| `store.blood` | Where the database lives, reading and changing the list |
| `import.blood` | The schema and the one-time JSON import |
| `main.blood` | The command line |
| `view.blood` | The full-screen view |
| `gui.blood` | The desktop window |
| `api.blood` | The JSON API and server |
| `web.blood` | The web page |
| `*_tests.blood` | Tests |

## License

[MIT](LICENSE)
