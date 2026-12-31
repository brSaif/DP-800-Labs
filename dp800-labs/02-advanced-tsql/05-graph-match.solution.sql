-- Table of contents
-- Initial Setup
-- Task 1 - Report Alice's direct follows
-- Task 2 - Recommend second-degree contacts
-- Task 3 - Find mutual follows
-- Task 4 - Report shortest follow paths

-- Initial Setup
-- M2-05 solution. Run after M1-04 creates dbo.Person and dbo.Follows.
USE Dp800Lab;
GO

-- Task 1 - Report Alice's direct follows
SELECT p2.PersonId, p2.Name
FROM dbo.Person AS p1, dbo.Follows AS f, dbo.Person AS p2
WHERE MATCH(p1-(f)->p2) AND p1.Name = N'Alice'
ORDER BY p2.PersonId; -- Ben, Cara.


-- Task 2 - Recommend second-degree contacts
WITH TwoHops AS
(
    SELECT p3.PersonId FROM dbo.Person AS p1, dbo.Follows AS f1, dbo.Person AS p2,
           dbo.Follows AS f2, dbo.Person AS p3
    WHERE MATCH(p1-(f1)->p2-(f2)->p3) AND p1.Name = N'Alice' AND p3.PersonId <> p1.PersonId
), Direct AS
(
    SELECT p2.PersonId FROM dbo.Person AS p1, dbo.Follows AS f, dbo.Person AS p2
    WHERE MATCH(p1-(f)->p2) AND p1.Name = N'Alice'
), NewContacts AS
(
    SELECT PersonId FROM TwoHops EXCEPT SELECT PersonId FROM Direct
)
SELECT p.PersonId, p.Name FROM NewContacts AS n JOIN dbo.Person AS p ON p.PersonId = n.PersonId
ORDER BY p.PersonId; -- Dev, Eva.


-- Task 3 - Find mutual follows
SELECT p1.Name AS PersonA, p2.Name AS PersonB
FROM dbo.Person AS p1, dbo.Follows AS f1, dbo.Person AS p2, dbo.Follows AS f2
WHERE MATCH(p1-(f1)->p2 AND p2-(f2)->p1) AND p1.PersonId < p2.PersonId
ORDER BY p1.Name, p2.Name; -- Alice and Ben.


-- Task 4 - Report shortest follow paths
SELECT src.Name AS StartPerson,
       LAST_VALUE(dst.Name) WITHIN GROUP (GRAPH PATH) AS Destination,
       CONCAT(src.Name, N' > ', STRING_AGG(dst.Name, N' > ') WITHIN GROUP (GRAPH PATH)) AS FollowPath
FROM dbo.Person AS src, dbo.Follows FOR PATH AS f, dbo.Person FOR PATH AS dst
WHERE MATCH(SHORTEST_PATH(src(-(f)->dst)+)) AND src.Name = N'Alice';
-- All 19 other nodes are reachable. Either two-hop route to Dev is a shortest path.
-- A cycle can also yield a path back to Alice. SHORTEST_PATH returns one path per destination.
