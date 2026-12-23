# Pots on devil

Plan, 2026-12-23. Use one persistent Linux account on devil. Start with
OpenCode and Rex. The [Pots bot](https://pots.sh) is optional.

| Account | Work                            | Access                                        |
| ------- | ------------------------------- | --------------------------------------------- |
| `bf`    | Personal development and review | Owner                                         |
| `ai`    | Supervised work                 | [Existing operator account](ai.md)            |
| `pots`  | Queued work                     | Own clones, terminals and capped model access |

## First session

1. Declare `pots` in omni with a private home and a resource limit.
   Use a separate user service for OpenCode. Give it its own state,
   authentication and port. Run Rex as `pots`. Enable linger so both
   services survive disconnects.
2. Let bf select `pots` through the existing Rex login server from anti.
   Start with local OpenCode access through Rex. For browser or phone
   access, use a separate authenticated tailnet endpoint.
3. After bf activates devil, open a shell as `pots`. Confirm the UID,
   private home, service identity and terminal ownership. Confirm that
   `pots` cannot enter `ai` or `bf` sessions or read their private files.
4. Clone public infra into `~/Projects/infra` as `pots`. Run `just check`
   in the project flake. Use a named Rex session for the checks. Disconnect
   and reconnect from anti. Verify that bf can inspect and take over.
5. Add a dedicated LiteLLM key with a spending cap and rate limit. Ask
   OpenCode to repeat the check. Compare the revision and result. Test
   what happens when the budget runs out before scheduling work.

## Limits

Linux accounts share the kernel and network. They do not enforce a domain
allowlist. Check access to local services before running unattended work.
Keep authentication on both OpenCode services. Never give Pots the `ai`
server password, Rex socket, SSH agent, forge write credentials, kubeconfig,
sudo or personal model logins. A model key available to the account must
be treated as readable by its tools.

Use one task at a time. Keep edits in a local branch. Report the starting
revision, diff, checks and remaining problems in the session. Stop on
missing access, budget exhaustion or a time limit. Only bf approves
publication. Add scheduling or Discord reports after the [supervised
pilot](software-factory.md) works.
