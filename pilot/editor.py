"""Offline editorial command. Only titles already in the public FAQ are eligible."""

import server, knowledge

if __name__ == "__main__":
    title = input("Published FAQ title: ")
    items = knowledge.lookup(title)
    if not items:
        raise SystemExit("Unknown title")
    print(server.suggest(items[0]["questions"][0])["answer"])
