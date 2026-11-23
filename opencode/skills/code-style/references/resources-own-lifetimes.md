# Resources Own Lifetimes

Acquire a resource and establish its cleanup as one indivisible lifecycle. A usable resource must never exist before successful acquisition or remain observable after release.

The lifecycle owner must guarantee cleanup on success, failure, and partial startup. Release dependent resources before their dependencies.

Use the target language's native deterministic-lifetime mechanism. The mechanism varies; atomic acquisition, valid lifetime, and guaranteed reverse-order release do not.
