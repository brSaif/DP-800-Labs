/*
    Procedure: SalesLT.usp_GetCustomerOrderSummary
    Purpose: Summarize customer orders and discounted line amounts before tax and freight.
    Author: Codex
*/
CREATE OR ALTER PROCEDURE SalesLT.usp_GetCustomerOrderSummary
    @CustomerID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Aggregate detail rows per order before counting orders per customer.
        ;WITH OrderAmounts AS
        (
            SELECT
                h.SalesOrderID,
                h.CustomerID,
                h.OrderDate,
                SUM(COALESCE(d.LineTotal, 0)) AS OrderAmount
            FROM SalesLT.SalesOrderHeader AS h
            LEFT JOIN SalesLT.SalesOrderDetail AS d
                ON d.SalesOrderID = h.SalesOrderID
            WHERE @CustomerID IS NULL OR h.CustomerID = @CustomerID
            GROUP BY h.SalesOrderID, h.CustomerID, h.OrderDate
        ),
        CustomerOrders AS
        (
            SELECT
                CustomerID,
                COUNT(*) AS TotalOrders,
                SUM(OrderAmount) AS TotalOrderAmount,
                MAX(OrderDate) AS LastOrderDate
            FROM OrderAmounts
            GROUP BY CustomerID
        )
        SELECT
            CONCAT(c.FirstName, N' ', c.LastName) AS CustomerName,
            COALESCE(o.TotalOrders, 0) AS TotalOrders,
            COALESCE(o.TotalOrderAmount, 0) AS TotalOrderAmount,
            o.LastOrderDate
        FROM SalesLT.Customer AS c
        LEFT JOIN CustomerOrders AS o
            ON o.CustomerID = c.CustomerID
        WHERE @CustomerID IS NULL OR c.CustomerID = @CustomerID
        ORDER BY c.CustomerID;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;
END;
GO
