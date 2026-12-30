USE AdventureWorksLT2025;
GO

SELECT TOP (5) ProductID, Name, ListPrice
FROM SalesLT.Product

SELECT TOP (5) ProductCategoryID, Name
FROM SalesLT.ProductCategory

/*
FO JSON PATH
*/

SELECT ProductID, Name, Color, ListPrice
FROM SalesLT.Product
WHERE Color IS NOT NULL
FOR JSON PATH

SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.ListPrice,
    JSON_OBJECT('CategoryId': pc.ProductCategoryID,
                'CategoryName': pc.Name) AS Category
FROM SalesLT.Product p
INNER JOIN SalesLT.ProductCategory pc 
ON p.ProductCategoryID = pc.ProductCategoryID
ORDER BY p.ListPrice DESC
FOR JSON PATH


/* CTE WITH JSON */

 WITH RankedProducts AS (
     SELECT 
         p.ProductID,
         p.Name AS ProductName,
         pc.Name AS CategoryName,
         p.ListPrice,
         ROW_NUMBER() OVER (
             PARTITION BY pc.ProductCategoryID 
             ORDER BY p.ListPrice DESC
         ) AS PriceRank
     FROM SalesLT.Product AS p
     INNER JOIN SalesLT.ProductCategory AS pc
         ON p.ProductCategoryID = pc.ProductCategoryID
     WHERE p.ListPrice > 0
 )
 SELECT 
     ProductID,
     ProductName,
     CategoryName,
     ListPrice,
     PriceRank
 FROM RankedProducts
 WHERE PriceRank <= 3
 ORDER BY CategoryName, PriceRank
 FOR JSON PATH, ROOT('TopProducts');

 /* PARSE JSON DATA WITH CTE */

  DECLARE @ProductUpdates NVARCHAR(MAX) = N'[
     {"ProductID": 680, "NewPrice": 1250.00},
     {"ProductID": 706, "NewPrice": 1450},
     {"ProductID": 707, "NewPrice": 38.99}
 ]';


SELECT ProductID, NewPrice
FROM OPENJSON(@ProductUpdates)
WITH (
    ProductID int '$.ProductID',
    NewPrice DECIMAL(18,2) '$.NewPrice'
);

/* PARSE JSON WITH EXISTING DATA */

  DECLARE @ProductUpdatesTwo NVARCHAR(MAX) = N'[
     {"ProductID": 680, "NewPrice": 1250.00},
     {"ProductID": 706, "NewPrice": 1450},
     {"ProductID": 707, "NewPrice": 38.99}
 ]';


SELECT
     p.ProductID,
     p.Name,
     p.ListPrice AS CurrentPrice,
     pu.NewPrice,
     pu.NewPrice - p.ListPrice AS PriceDifference
 FROM SalesLT.Product p
 INNER JOIN OPENJSON(@ProductUpdatesTwo)
 WITH (
    ProductID int '$.ProductID',
    NewPrice DECIMAL(18,2) '$.NewPrice'
) pu
ON p.ProductID = pu.ProductID

/* END HERE*/