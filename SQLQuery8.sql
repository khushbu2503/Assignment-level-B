--Triggers

--Question 1:
--If someone cancels an order in northwind database, then you want to delete that order from the Orders table. 
--But you will not be able to delete that Order before deleting the records from Order Details table for that particular order due to referential integrity constraints.
--Create an INSTEAD OF DELETE trigger on Orders table to first delete everything in order details table and then delete that order from the Orders table.

--1️. Drop Existing Foreign Key 
ALTER TABLE Sales.SalesOrderDetail
DROP CONSTRAINT FK_SalesOrderDetail_SalesOrderHeader_SalesOrderID;

--2.Create Foreign Key with ON DELETE CASCADE
ALTER TABLE Sales.SalesOrderDetail
ADD CONSTRAINT FK_SalesOrderDetail_SalesOrderHeader_SalesOrderID
FOREIGN KEY (SalesOrderID)
REFERENCES Sales.SalesOrderHeader(SalesOrderID)
ON DELETE CASCADE;

-- Step 1: Find an actual SalesOrderID to delete
SELECT TOP 5 SalesOrderID FROM Sales.SalesOrderHeader ORDER BY SalesOrderID DESC;

-- Step 2: Use a real number in the DELETE statement, for example:
DELETE FROM Sales.SalesOrderHeader
WHERE SalesOrderID = 75123;


--Question 2:
--When an order is placed for X units of product Y, we must first check the Products table to ensure that there is sufficient stock to fill the order. 
--This trigger will operate on the Order Details table. If sufficient stock exists, fill the order and decrement X units from the UnitsInStock column in Products.
--If insufficient stock exists, refuse the order and notify the user that the order could not be filled because of insufficient stock.


CREATE TRIGGER trg_CheckStockBeforeInsert
ON Sales.SalesOrderDetail
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Check stock in Production.ProductInventory (assuming LocationID = 1 for example)
    IF EXISTS (
        SELECT 1
        FROM INSERTED i
        JOIN Production.ProductInventory pi ON i.ProductID = pi.ProductID
        WHERE pi.LocationID = 1 AND i.OrderQty > pi.Quantity
    )
    BEGIN
        RAISERROR('Order could not be filled because of insufficient stock.', 16, 1);
        RETURN;
    END

    -- Insert into Sales.SalesOrderDetail if stock is sufficient
    INSERT INTO Sales.SalesOrderDetail (SalesOrderID, SalesOrderDetailID, CarrierTrackingNumber, OrderQty, ProductID, SpecialOfferID, UnitPrice, UnitPriceDiscount, rowguid, ModifiedDate)
    SELECT 
        i.SalesOrderID,
        i.SalesOrderDetailID,
        i.CarrierTrackingNumber,
        i.OrderQty,
        i.ProductID,
        i.SpecialOfferID,
        i.UnitPrice,
        i.UnitPriceDiscount,
        i.rowguid,
        i.ModifiedDate
    FROM INSERTED i;

    -- Decrement the stock in Production.ProductInventory (assuming LocationID = 1)
    UPDATE pi
    SET pi.Quantity = pi.Quantity - i.OrderQty
    FROM Production.ProductInventory pi
    JOIN INSERTED i ON pi.ProductID = i.ProductID
    WHERE pi.LocationID = 1;
END;

-- Check stock for a product at LocationID = 1
SELECT ProductID, Quantity FROM Production.ProductInventory WHERE LocationID = 1;

-- Attempt to insert order detail (adjust columns and data accordingly)
SET IDENTITY_INSERT Sales.SalesOrderDetail ON;

INSERT INTO Sales.SalesOrderDetail 
    (SalesOrderID, SalesOrderDetailID, CarrierTrackingNumber, OrderQty, ProductID, SpecialOfferID, UnitPrice, UnitPriceDiscount, rowguid, ModifiedDate)
VALUES
    (43659, 100000, NULL, 2, 897, 1, 20.00, 0, NEWID(), GETDATE());

SET IDENTITY_INSERT Sales.SalesOrderDetail OFF;



