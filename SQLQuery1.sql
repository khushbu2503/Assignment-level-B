--STORED PROCEDURES
-- Question 1:
-- Create a procedure InsertOrderDetails that takes OrderID, ProductID, UnitPrice, Quantity, Discount 
-- as input parameters and inserts that order information in the Order Details table. After each order inserted, 
-- check the @@rowcount value to make sure that order was inserted properly. 
-- If for any reason the order was not inserted, print the message: 
-- "Failed to place the order. Please try again."

-- Also your procedure should have these functionalities:
-- - Make the UnitPrice and Discount parameters optional.
-- - If no UnitPrice is given, then use the UnitPrice value from the product table.
-- - If no Discount is given, then use a discount of 0.
-- - Adjust the quantity in stock (UnitsInStock) for the product by subtracting the quantity sold from inventory.
-- - If there is not enough of a product in stock, abort the stored procedure without making any changes to the database.
-- - Print a message if the quantity in stock of a product drops below its Reorder Level as a result of the update.


-- DROP and CREATE the procedure 
IF OBJECT_ID('dbo.InsertOrderDetails', 'P') IS NOT NULL
    DROP PROCEDURE dbo.InsertOrderDetails;
GO

CREATE PROCEDURE dbo.InsertOrderDetails
    @OrderID INT,
    @ProductID INT,
    @UnitPrice MONEY = NULL,
    @Quantity INT,
    @Discount FLOAT = 0
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @CurrentStock INT, @ReorderPoint INT, @SafetyStockLevel INT, @ProductPrice MONEY, @LocationID INT = 1;

        -- Fetch product price and stock information
        SELECT 
            @ProductPrice = ListPrice,
            @ReorderPoint = ReorderPoint,
            @SafetyStockLevel = SafetyStockLevel
        FROM Production.Product
        WHERE ProductID = @ProductID;

        -- Fetch stock quantity from ProductInventory (LocationID = 1 is commonly used for default)
        SELECT @CurrentStock = Quantity
        FROM Production.ProductInventory
        WHERE ProductID = @ProductID AND LocationID = @LocationID;

        -- Validate product existence
        IF @CurrentStock IS NULL
        BEGIN
            RAISERROR ('Product not found or no stock record.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- If UnitPrice is not provided, use ListPrice
        IF @UnitPrice IS NULL
            SET @UnitPrice = @ProductPrice;

        -- Check stock availability
        IF @Quantity > @CurrentStock
        BEGIN
            PRINT 'Not enough stock available. Transaction aborted.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Insert into SalesOrderDetail
        INSERT INTO Sales.SalesOrderDetail (SalesOrderID, ProductID, OrderQty, UnitPrice, UnitPriceDiscount)
        VALUES (@OrderID, @ProductID, @Quantity, @UnitPrice, @Discount);

        -- Check if insert succeeded
        IF @@ROWCOUNT = 0
        BEGIN
            PRINT 'Failed to place the order. Please try again.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Update stock in ProductInventory
        UPDATE Production.ProductInventory
        SET Quantity = Quantity - @Quantity
        WHERE ProductID = @ProductID AND LocationID = @LocationID;

        -- Check if quantity drops below ReorderPoint
        IF (@CurrentStock - @Quantity) < @ReorderPoint
        BEGIN
            PRINT 'Warning: Stock for this product has dropped below its Reorder Point.';
        END

        COMMIT TRANSACTION;
        PRINT 'Order placed successfully.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        PRINT 'An error occurred: ' + ERROR_MESSAGE();
    END CATCH
END;
GO


--Question 2:

--Create a procedure UpdateOrderDetails that takes OrderID, ProductID, UnitPrice, Quantity, and Discount, 
--and updates these values for that ProductID in that Order. 

--All the parameters except the OrderID and ProductID should be optional so that if the user wants to only 
--update Quantity, they should be able to do so without providing the rest of the values.

--You need to also make sure that if any of the values are being passed in as NULL, then you want to retain 
--the original value instead of overwriting with NULL. 

--To accomplish this, look for the ISNULL() function. Adjust the UnitsInStock value in the products table accordingly.


DROP PROCEDURE IF EXISTS UpdateOrderDetails;
GO

CREATE PROCEDURE UpdateOrderDetails
    @OrderID INT,
    @ProductID INT,
    @UnitPrice MONEY = NULL,
    @Quantity INT = NULL,
    @Discount FLOAT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE 
        @OldQuantity INT,
        @OldUnitPrice MONEY,
        @OldDiscount FLOAT,
        @NewQuantity INT,
        @StockAdjustment INT,
        @LocationID INT = 1;

    -- Step 1: Get existing values
    SELECT 
        @OldUnitPrice = UnitPrice,
        @OldQuantity = OrderQty,
        @OldDiscount = UnitPriceDiscount
    FROM Sales.SalesOrderDetail
    WHERE SalesOrderID = @OrderID AND ProductID = @ProductID;

    IF @OldQuantity IS NULL
    BEGIN
        PRINT 'Error: OrderID and ProductID combination not found.';
        RETURN 1;
    END

    -- Step 2: Use ISNULL to retain existing values if NULL passed
    SET @NewQuantity = ISNULL(@Quantity, @OldQuantity);
    SET @UnitPrice = ISNULL(@UnitPrice, @OldUnitPrice);
    SET @Discount = ISNULL(@Discount, @OldDiscount);

    -- Step 3: Update SalesOrderDetail
    UPDATE Sales.SalesOrderDetail
    SET 
        UnitPrice = @UnitPrice,
        OrderQty = @NewQuantity,
        UnitPriceDiscount = @Discount
    WHERE SalesOrderID = @OrderID AND ProductID = @ProductID;

    -- Step 4: Adjust inventory (optional if you're managing stock manually)
    SET @StockAdjustment = @OldQuantity - @NewQuantity;

    UPDATE Production.ProductInventory
    SET Quantity = Quantity + @StockAdjustment
    WHERE ProductID = @ProductID AND LocationID = @LocationID;

    PRINT 'Order detail updated successfully.';
END;
GO

--Question 3:

--Create a procedure GetOrderDetails that takes OrderID as input parameter 
--and returns all the records for that OrderID. 

--If no records are found in OrderDetails table, then it should print the line:
--“The OrderID XXXX does not exist”, where XXXX should be the OrderID entered by the user, 
--and the procedure should RETURN the value 1.


DROP PROCEDURE IF EXISTS GetOrderDetails;
GO

CREATE PROCEDURE GetOrderDetails
    @OrderID INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Check if the OrderID exists
    IF NOT EXISTS (
        SELECT 1 
        FROM Sales.SalesOrderDetail 
        WHERE SalesOrderID = @OrderID
    )
    BEGIN
        PRINT 'The OrderID ' + CAST(@OrderID AS VARCHAR) + ' does not exist';
        RETURN 1;
    END

    -- Return all order details for the given OrderID
    SELECT *
    FROM Sales.SalesOrderDetail
    WHERE SalesOrderID = @OrderID;
END;
GO

EXEC GetOrderDetails @OrderID = 43659;
EXEC GetOrderDetails @OrderID = 999999;  -- Assuming it doesn't exist



--Question 4:
--Create a procedure DeleteOrderDetails that takes OrderID and ProductID and deletes that 
--from Order Details table. Your procedure should validate parameters. It should return an 
--error code (-1) and print a message if the parameters are invalid. Parameters are valid if the 
--given OrderID appears in the table and if the given ProductID appears in that order.


DROP PROCEDURE IF EXISTS DeleteOrderDetails;
GO

CREATE PROCEDURE DeleteOrderDetails
    @OrderID INT,
    @ProductID INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Step 1: Check if the OrderID + ProductID combination exists
    IF NOT EXISTS (
        SELECT 1 
        FROM Sales.SalesOrderDetail 
        WHERE SalesOrderID = @OrderID AND ProductID = @ProductID
    )
    BEGIN
        PRINT 'Error: Either the OrderID does not exist or the ProductID is not part of that order.';
        RETURN -1; -- Custom error code
    END

    -- Step 2: Delete the row
    DELETE FROM Sales.SalesOrderDetail
    WHERE SalesOrderID = @OrderID AND ProductID = @ProductID;

    -- Step 3: Confirm deletion
    IF @@ROWCOUNT > 0
    BEGIN
        PRINT 'Order detail deleted successfully.';
    END
    ELSE
    BEGIN
        PRINT 'Unexpected error: No rows deleted.';
        RETURN -1;
    END
END;
GO

EXEC DeleteOrderDetails 
    @OrderID = 43659, 
    @ProductID = 776;

EXEC DeleteOrderDetails 
    @OrderID = 43659, 
    @ProductID = 9999;  -- Not part of that order

SELECT TOP 5 SalesOrderID, ProductID 
FROM Sales.SalesOrderDetail;


