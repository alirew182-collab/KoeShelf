# What could go wrong and what was done

[Русский](../PRODUCT_RISK_MODEL.md) · **English**

| Scenario | Consequences | Likelihood | How it is prevented | How it was checked |
|---|---|---|---|---|
| A database update is interrupted | The library does not open | Low | Steps in a transaction, a copy before the update | `regress_test` 01–03 |
| A voice recording is closed by accident | Lost work | High without protection | The recording is saved, and after a crash you are offered it back | `regress_w`, `regress_test` 05 |
| A sound file disappears | The project cannot be exported | Medium | The phrase is marked, the rest is exported | `regress_test` 04 |
| An invitation link reaches a stranger | A stranger on the server | Medium | Expiry, number of entries, withdrawal, approval, ban | `spaces_test` |
| A removed person keeps reading | The conversation leaks | Medium | The key is changed | `spaces_test` |
| A member poses as the owner | The server is taken over | Low | Signatures, rights in one function | `spaces_test`, the security report |
| Relays close or are blocked | No rooms over the internet | Medium | Four relays, an editable list, a room over Wi-Fi | One relay failing in tests |
| The owner loses the device | Nobody can manage the server | Medium | A transfer file under a password | A transfer test |
| A host opens unwanted pages for others | Shock, advertising | Medium | A question before opening, at most once every 3 seconds | Code, the security report |
| Someone else's book is a zip bomb | The app hangs | Low | An unpacking limit | `guard_test` |
| Someone else's backup points to a personal folder | Documents deleted | Low | Only the downloads folder is deleted from | `guard_test` |
| The voice file is swapped | Foreign code or rubbish | Low | SHA-256 in the app | `voices_test`, a live installation |
| The model is too heavy for a phone | The app closes | Medium | A warning; the device's voices remain | **Not checked on a phone** |
| A download uses up mobile data | Expense | Medium | A question on a mobile network | Code; not checked on a phone |
| A synthetic voice is passed off as a person | Deception | Low | No voice copying, a "program voices" label | Review |
| A child opens adult content | Harm | Medium | Genres can be hidden, the anime rating is shown | **There is no children's mode** |
| A newcomer cannot find a function | They leave | High before | Five sections, four large buttons, help | The critic's second assessment |
| A source extension turns out to be harmful | Foreign code with the app's rights | Medium | The person adds the repository, with a warning first; the app offers no repositories of its own | The warning — `sources_screen_test`; the extensions' code itself is not checked |
| Someone in a conversation learns a network address | Approximate location revealed | High, that is how a direct connection works | Stated before the first conversation, joining only by a button | `room_call_test` |
| The host shows the room a private page | An address leaks | Medium | Turned on by hand, a bar visible all the time, secrets removed, home addresses not sent | Code review |
| The catalog or a site is unavailable | An empty screen | High | The reason and Retry; saved items work | `simple_test`, `flows_test` |
| The owner gives out a build with their own AI key | Strangers use up the quota | Medium | The key is restricted to one service, `keys.json` is outside the sources | A warning in the summary |

Children's mode was postponed on purpose: the manga source does not state an age, and there is an open browser inside. A mode that cannot keep its promise is worse than an honest "Age: not given by the source".
