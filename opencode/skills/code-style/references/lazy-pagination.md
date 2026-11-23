# Lazy Pagination

Produce pages incrementally. Validate each page before yielding it. Let the consumer decide whether to continue, stop, flatten, filter, persist, or retry.

Yield the complete page when pagination metadata can affect caller policy. Expose a caller-controlled safety limit or enough information to report that more data exists.

Detect invalid continuation behavior required by the provider contract, such as a repeated token. Keep policy retries under caller control.
