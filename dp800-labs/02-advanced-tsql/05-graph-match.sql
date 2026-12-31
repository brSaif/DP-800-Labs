-- Table of contents
-- Initial Setup
-- Task 1 - Report Alice's direct follows
-- Task 2 - Recommend second-degree contacts
-- Task 3 - Find mutual follows
-- Task 4 - Report shortest follow paths

-- Initial Setup
-- Graph queries with MATCH
-- Dp800Lab after M1-04 social graph fixture.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Report Alice's direct follows
-- Return PersonId and Name of each person Alice follows using MATCH, ordered by ID.


-- Record verification results here.

-- Task 2 - Recommend second-degree contacts
-- Return distinct PersonId and Name reached by exactly two follows from Alice, excluding Alice and
-- direct follows; order by ID.


-- Record verification results here.

-- Task 3 - Find mutual follows
-- Return PersonA and PersonB for each bidirectional follow pair once, sorted by names.


-- Record verification results here.

-- Task 4 - Report shortest follow paths
-- For Alice, return StartPerson, Destination and the name chain separated by > for a shortest directed
-- path to each reachable destination. Use SHORTEST_PATH and graph-path aggregation; explain tied paths
-- and cycles.


-- Record verification results here.
