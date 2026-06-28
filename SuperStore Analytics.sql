
/* List top 10 customers by total sales amount.
Show CustomerID, full name and total sales */

select c.FirstName + ' ' + c.LastName as CustomerName,
SUM(s.Price) as TotalSales
from Customer c 
join Sales s
on c.ID = s.CustomerID
group by c.ID,c.FirstName,c.LastName
order by TotalSales desc 

/* Show total sales per month for the year 2023, ordered by month */

select DateName(mm,OrderDate) as MonthName ,
Month(OrderDate) as MonthID,
SUM(Price) as TotalSales
from Sales
where Year(OrderDate) = 2023
group by Month(OrderDate),DateName(mm,OrderDate)
order by MonthID asc

select DATEFROMPARTS(year(OrderDate),month(OrderDate),1) as MonthStart,
SUM(Price) as TotalSales
from Sales
where Year(OrderDate) = 2023
group by DATEFROMPARTS(year(OrderDate),month(OrderDate),1)
order by MonthStart asc

/* Find out the products that have never been sold */

select p.ProductID,p.ProductName,p.Category from Products p 
full join Sales s on p.ProductID = s.ProductID
where OrderID is NULL


/* Find how many new customers were acquired in 2022 and show their name and CustomerID*/
with new_customers as(
select distinct CustomerID
from Sales
where Year(OrderDate) in (2020,2021,2022) and  CustomerID not in (

select distinct CustomerID from Sales 
where Year(OrderDate) in (2020,2021)
))

select n.CustomerID,
c.FirstName + ' ' + c.LastName as CustomerName
from new_customers n 
join Customer c on n.CustomerID = c.ID

/* Calculate the profit margin (Profit / Sales) percentage for each category */

select p.Category,
Cast(SUM(s.Profit)/SUM(s.Price) * 100 as decimal(10,2)) as ProfitMarginPercentage
from
Sales s 
join products p on s.ProductID = p.ProductID
group by p.Category;

/* For each category show date-wise sales and a running total of sales over time */
with DateWiseSales as (
select p.Category,s.OrderDate,
SUM(s.Price) as DailySales
from Sales s 
join Products p on s.ProductID = p.ProductID
group by p.Category,s.OrderDate)

select *,
SUM(DailySales) over (partition by Category order by DailySales desc
rows between unbounded preceding and current row) as RunningTotal
from DateWiseSales;

/* Get the most recent order for each customer */

with RecentOrder as (
select *,
rank() over (partition by c.FirstName + ' ' + C.LastName 
order by s.OrderDate desc )as OrderTimeRanking,
c.FirstName + ' ' + C.LastName AS CustomerName 
from Sales s
join Customer c on s.CustomerID = c.ID)

select OrderID,CustomerID,OrderDate from RecentOrder
where OrderTimeRanking = 1
order by CustomerID asc

/* Classify Customers based on their total sale. Show CustomerID, Name, Total Sales */

select s.CustomerID,
c.FirstName + ' ' + c.LastName as Name,
SUM(s.Price) as TotalSales,
case when SUM(s.Price) >= 15000 then 'Platium'
when SUM(s.Price) between 10000 and  15000 then 'Gold'
when SUM(s.Price) between 5000 and 10000 then 'Silver'
else  'Bronze'
end as CustomerType
from Sales s
join Customer c on s.CustomerID = c.ID
group by s.CustomerID,c.FirstName + ' ' + c.LastName
order by TotalSales desc

/* For each category, find the product with the highest total sales. If tie exists, show all tied products */

with CategoryRanking AS (
select p.Category,
p.ProductName,
SUM(s.Price) as TotalSales,
rank () over (partition by p.Category order by SUM(s.Price) desc) as Ranking
from Sales s
join Products p on s.ProductID = p.ProductID
group by p.Category,p.ProductName )

select * from CategoryRanking
where Ranking = 1;

/*  Actual vs Target Sales by Category & Year */

with TargetSalesTable AS(
select Category, replace(year,'_Sales','') as SalesYear,TargetSales
from 
(select * from TargetSales
unpivot(TargetSales for year  in ([2020_Sales],
[2021_Sales],[2022_Sales],[2023_Sales]))u)t
),

ActualSalesTable AS(
select p.Category, 
year(s.OrderDate) as SalesYear,
sum(s.Price) as ActualSales
from Sales s 
join Products p on s.ProductID = p.ProductID
group by p.Category,year(s.OrderDate)
)

select t.Category,
t.SalesYear,
t.TargetSales,
a.ActualSales
from TargetSalesTable t
left join ActualSalesTable a 
on t.Category = a.Category
and t.SalesYear = a.SalesYear