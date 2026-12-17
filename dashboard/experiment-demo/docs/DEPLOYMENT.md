# Before real participants use this

**This version cannot collect research data.** Answers go to the browser console and are lost when the page closes. Nothing is encrypted, sent or stored.

## Needed first

| Need | Detail |
|---|---|
| Ethics approval and consent | No consent text exists in the original, so none was made up. Approved text belongs before the welcome page, and the answer must be recorded. |
| Server and database | `js/save_data_json.js` has four functions to connect: `check_metadata`, `save_data_json`, `save_session_restart_info` and `save_data_backup`. They must keep their names and the shape of their data. The original server code is not in the repository. |
| Saving failures | The demo never fails to save. The real version must handle lost connections, retries and a message to the participant. |
| Returning participants | The server must recognise a person, keep their form fixed and return their finished checkpoints. |
| Participant IDs | Decide where they come from. The demo makes a random one. |
| A proper ending | Connect "Exit experiment" to a completion page. Decide whether the CSV download should exist at all, since it hands participants their raw data. |
| Privacy | Where data is kept, who can see it, how long, and how someone can withdraw |
| HTTPS hosting | The included launchers are for one computer only |
| Access control | Server-side sign-in for anything private. The hidden researcher menu is not protection. For real use, delete it. |
| Simulation and settings in the address | Anyone can edit the address. The server should decide the form and settings. |
| Shipley items | Need permission from the publisher |
| Researcher decisions | See [changes to approve](RESEARCHER_APPROVAL.md) and [known bugs](KNOWN_BUGS.md) |

## Also advised

- Delete `tasks.html` and `results.html` on the real study site. They show the correct answers.
- Compress the 47 MB and 39 MB animations, after approval.
- Set `DEMO: false` only once answers are really stored.
- Run a pilot on the devices participants will use, then check the saved data against the CSV.
