--Views

--Question 1:
--Create a view vwCustomerOrders which returns CompanyName, OrderID, OrderDate, ProductID, ProductName, Quantity, UnitPrice, Quantity * od.UnitPrice.

CREATE VIEW vwCustomerOrders AS
SELECT 
    s.Name AS CompanyName,
    o.SalesOrderID AS OrderID,
    o.OrderDate,
    od.ProductID,
    p.Name AS ProductName,
    od.OrderQty AS Quantity,
    od.UnitPrice,
    (od.OrderQty * od.UnitPrice) AS TotalAmount
FROM 
    Sales.Customer c
JOIN 
    Sales.Store s ON c.StoreID = s.BusinessEntityID
JOIN 
    Sales.SalesOrderHeader o ON c.CustomerID = o.CustomerID
JOIN 
    Sales.SalesOrderDetail od ON o.SalesOrderID = od.SalesOrderID
JOIN 
    Production.Product p ON od.ProductID = p.ProductID;

--1. View All Records
SELECT * FROM vwCustomerOrders;

--2.Get Orders for a Specific Company (Example: 'Bike World')
SELECT * 
FROM vwCustomerOrders
WHERE CompanyName = 'Bike World';

--3.Get Orders after a Specific Date
SELECT * 
FROM vwCustomerOrders
WHERE OrderDate >= '2013-01-01';

--4.Top 10 Orders by Total Amount
SELECT TOP 10 *
FROM vwCustomerOrders
ORDER BY TotalAmount DESC;

--5.Total Sales per Company
SELECT 
    CompanyName, 
    SUM(TotalAmount) AS TotalSales
FROM 
    vwCustomerOrders
GROUP BY 
    CompanyName
ORDER BY 
    TotalSales DESC;

--6.Products Sold by Each Company
SELECT 
    CompanyName, 
    ProductName, 
    SUM(Quantity) AS TotalQuantity
FROM 
    vwCustomerOrders
GROUP BY 
    CompanyName, ProductName
ORDER BY 
    CompanyName, TotalQuantity DESC;

--7.Orders for a Specific Product (Example: 'Road-150 Red, 62')
SELECT * 
FROM vwCustomerOrders
WHERE ProductName = 'Road-150 Red, 62';


--Question 2: 
--Create a copy of the above view and modify it so that it only returns the above information for orders that were placed yesterday.

IF OBJECT_ID('vwCustomerOrdersYesterday', 'V') IS NOT NULL
    DROP VIEW vwCustomerOrdersYesterday;

CREATE VIEW vwCustomerOrdersYesterday AS
SELECT 
    s.Name AS CompanyName,
    o.SalesOrderID AS OrderID,
    o.OrderDate,
    od.ProductID,
    p.Name AS ProductName,
    od.OrderQty AS Quantity,
    od.UnitPrice,
    (od.OrderQty * od.UnitPrice) AS TotalAmount
FROM 
    Sales.Customer c
JOIN 
    Sales.Store s ON c.StoreID = s.BusinessEntityID
JOIN 
    Sales.SalesOrderHeader o ON c.CustomerID = o.CustomerID
JOIN 
    Sales.SalesOrderDetail od ON o.SalesOrderID = od.SalesOrderID
JOIN 
    Production.Product p ON od.ProductID = p.ProductID
WHERE 
    CAST(o.OrderDate AS DATE) = CAST(DATEADD(DAY, -1, GETDATE()) AS DATE);

SELECT * FROM vwCustomerOrdersYesterday;


--Question 3:
--Use a CREATE VIEW statement to create a view called MyProducts. Your view should 
--contain the ProductID, ProductName, QuantityPerUnit and UnitPrice columns from the 
--Products table. It should also contain the CompanyName column from the Suppliers table 
--and the CategoryName column from the Categories table. Your view should only contain 
--products that are not discontinued.

CREATE VIEW MyProducts AS
SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.ProductNumber AS QuantityPerUnit,
    p.ListPrice AS UnitPrice,
    v.Name AS CompanyName,
    pc.Name AS CategoryName
FROM 
    Production.Product p
JOIN 
    Purchasing.ProductVendor pv ON p.ProductID = pv.ProductID
JOIN 
    Purchasing.Vendor v ON pv.BusinessEntityID = v.BusinessEntityID
JOIN 
    Production.ProductSubcategory pc ON p.ProductSubcategoryID = pc.ProductSubcategoryID
WHERE 
    p.DiscontinuedDate IS NULL;  -- Assuming discontinued products have a DiscontinuedDate

SELECT * FROM MyProducts;
