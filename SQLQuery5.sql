--Functions

--Question 1:
--Create a function that takes an input parameter type datetime and returns the date in the 
--format MM/DD/YYYY. Example: input ‘2006-11-21 23:34:05.920’, output should be 11/21/2006.

CREATE FUNCTION fn_FormatDate_MMDDYYYY (@InputDate DATETIME)
RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @FormattedDate VARCHAR(10);

    SET @FormattedDate = RIGHT('0' + CAST(MONTH(@InputDate) AS VARCHAR(2)), 2) + '/' +
                         RIGHT('0' + CAST(DAY(@InputDate) AS VARCHAR(2)), 2) + '/' +
                         CAST(YEAR(@InputDate) AS VARCHAR(4));

    RETURN @FormattedDate;
END;
GO

SELECT dbo.fn_FormatDate_MMDDYYYY('2006-11-21 23:34:05.920') AS FormattedDate;

--Question 2:
--Create a function that takes an input parameter type datetime and returns the date in the format YYYYMMDD.

CREATE FUNCTION fn_FormatDate_YYYYMMDD (@InputDate DATETIME)
RETURNS VARCHAR(8)
AS
BEGIN
    DECLARE @FormattedDate VARCHAR(8);

    SET @FormattedDate = 
        RIGHT('0000' + CAST(YEAR(@InputDate) AS VARCHAR(4)), 4) +
        RIGHT('0' + CAST(MONTH(@InputDate) AS VARCHAR(2)), 2) +
        RIGHT('0' + CAST(DAY(@InputDate) AS VARCHAR(2)), 2);

    RETURN @FormattedDate;
END;
GO

SELECT dbo.fn_FormatDate_YYYYMMDD('2006-11-21 23:34:05.920') AS FormattedDate;