create database ecommerce_project;
use ecommerce_project;

/* 
E-Commerce Management System
The objective of this eCommerce Data Management System project is to develop and 
implement efficient SQL-based solutions to manage, analyze, and automate critical business operations 
within an online retail platform. 
This includes customer loyalty tracking, sales classification, advanced reporting using pivoting techniques, 
data aggregation, and optimized stock and order management. 
The project also integrates stored procedures and database triggers to 
ensure seamless data integrity, real-time updates, and business logic automation.
*/

-- ------------------------------------------------------
-- fact table
select * from orders;	-- o

-- dimension tables
select * from customers;	-- c
select * from shipping;     -- s
select * from products;		-- p
select * from payments;		-- a

alter table orders modify order_id int primary key; 
alter table customers modify customer_id int primary key;
alter table shipping modify order_id int primary key;
alter table products modify product_id int primary key;
alter table payments modify order_id int primary key;

alter table shipping modify shipping_id int unique;
alter table payments modify payment_id int unique;

alter table customers modify account_created date;
alter table customers modify last_login date;
alter table orders modify order_date date;

-- creating data modeling
-- orders -> customers
alter table orders add constraint orders_cus_fb 
foreign key (customer_id) references customers(customer_id);

-- orders -> products
alter table orders add constraint orders_pro_fb
foreign key (product_id) references products(product_id); 

-- payments -> orders
alter table payments add constraint orders_pay_fb
foreign key (order_id) references orders(order_id);

-- shipping -> orders
alter table shipping add constraint orders_ship_fb
foreign key (order_id) references orders(order_id);

describe payments;
describe orders;
describe products;
describe customers;
describe shipping;

-- ------------------------------------------------

-- OBJECTIVES
/*
1. Update loyalty points for customers based on age.
	-	age <25 then add 10 loyalty points
	-	age between 25 and 40 then add 20  loyalty points
	-	otherwise add 5 loyalty points
*/

select * from customers;
select customer_id,customer_name,age,loyalty_points from customers order by customer_id limit 5;

update customers set loyalty_points = loyalty_points +
case when age < 25 then 10
when age >= 25 and age < 40 then 20
else 5 end;

select customer_id,customer_name,age,loyalty_points from customers order by customer_id limit 5;
	-- Updated customer loyalty points depending on their ages.
-- -------------------------------------------------------
/*
2. Get total order value per country and classify sales category.
	-	(Sales category Criteria)
		-	sum(order_value) >100000 then "High"
		-	sum(order_Value) between 50000 and 100000 then "medium"
		-	other wise Low
*/

select * from orders;		-- o
select * from customers;	-- c

-- Before doing this, I just wanted to know which countries there are and their order values.
-- Ecommerce has expanded across 243 countries 
select count(distinct country) as unique_countries from customers;
-- Chile has the highest total order value
select c.country,round(sum(o.order_value)) as total_order_value from orders o
join customers c on o.customer_id = c.customer_id
group by c.country 
order by total_order_value desc;

-- left - orders (o), right - customers (c)
select c.country,round(sum(o.order_value)) as total_order_value,
case when round(sum(o.order_value)) > 100000 then 'High'
when round(sum(o.order_value)) <= 50000 and round(sum(o.order_value)) > 100000 then 'Medium'
else 'low' end as sales_category
from orders o 
join customers c on o.customer_id = c.customer_id
group by c.country 
order by total_order_value desc;

-- ---------------------------------------------------------
/* 
3. Pivot total order quantity per payment method.
	-	Payment_method = 'credit card" then add qty(Group) as Credit_card_qty
	-	payment_method = 'paypal' then  add qty(Group) as pay_pal_qty
	-	payment_method = 'cash' then add qty (group) as cash_qty
*/
select * from orders;		-- o

-- Pivoting total order quantity by payment method.

-- lets see without pivot
select payment_method,sum(quantity) as total_quantity 
from orders 
group by payment_method 
order by total_quantity desc;
-- Unfortunately, there is no cash payment available, which was required for the analysis.
-- Payment methods are Bank transfer, Credit card and paypal

-- with pivot
select payment_method,sum(case when payment_method = 'bank transfer' then quantity else '-' end) as bank_transfer_quantity,
sum(case when payment_method = 'credit card' then quantity else '-' end) as credit_card_quantity,
sum(case when payment_method = 'paypal' then quantity else '-' end)as paypal_quantity,
sum(case when payment_method = 'cash' then quantity else '-' end)as cash_quantity,
sum(quantity)as total_quantity
from orders
group by payment_method
order by total_quantity desc;

-- -------------------------------------------------------------
/*
 4. (Joins with Subquery) Find top 3 customers by total order value and Customer_id (using Rank).
Hint: Write an SQL query to retrieve the top 3 customers who have spent the 
highest total amount across all their orders.  
*/

select * from orders;			-- o
select * from customers;		-- p

-- Let’s find the output to identify the top 3 customers
-- without using subquery and rank
select c.customer_id,c.customer_name,round(sum(o.order_value)) as customers_order_value 
from customers c 
join orders o on c.customer_id = o.customer_id
group by c.customer_id,c.customer_name
order by customers_order_value desc limit 3;
-- Thomas cox, Jamie Sullivan and clayton Garcia are top 3 customers

-- Now lets do this query using Joins with subquery and rank (in window functions)
select customer_id,customer_name,customer_order_value from 
(select c.customer_id,c.customer_name,round(sum(o.order_value)) as customer_order_value,
rank()over(order by sum(o.order_value) desc) from customers c 			-- using rank and over window functions 
join orders o on c.customer_id = o.customer_id
group by c.customer_id,c.customer_name) as customer_rank
order by customer_order_value desc limit 3;								-- taking top 3

-- ----------------------------------------------------------------------------
/*
5. Task: Find products that have been ordered more than the average quantity.
	Hint : Write an SQL query to identify products that are ordered in quantities 
	higher than the average order quantity across all products.
*/

select * from orders;		-- o
select * from products;		-- p

-- Finding products that are ordered more than the average quantity using subqueries
select p.product_id,p.product_name,sum(o.quantity) as total_quantity
from orders o
join products p on p.product_id=o.product_id
group by product_id,product_name
having sum(quantity) >
(select avg(quantity)from orders);

-- Just product id and without joins
select product_id,sum(quantity) as total_quantity from orders
group by product_id having sum(quantity)>(select avg(quantity) from orders);

-- -----------------------------------------------------------------
/*
6. Get all orders for a specific customer using customer_id
	Hint : stored in procedures using In parameter
*/

select * from orders;	-- o
select * from customers; -- c

-- creating in parameter named 'order_customer_id' and assigning it the value of customer_id

delimiter //
create procedure specific_customer (in order_customer_id int)
begin
select * from orders where customer_id = order_customer_id;
end //
delimiter ;

call specific_customer(27);				

-- ------------------------------------------------------------------------------
/*
7. Return the total spending of a customer.
	Hint : stored in procedure using in out parameter and then return the spending customers
*/

select * from customers;	-- c
select * from orders;		-- o

-- showing the total spending of a customer using procedure - inout parameter and 
-- returing the customer details
delimiter //
create procedure customer_spending (in p_customer_id int, inout total_customer_spending int)
begin
select sum(order_value) into total_customer_spending from orders 
where customer_id = p_customer_id;
end // 
delimiter ;
        
call customer_spending(757,@total_customer_spending);		
select order_id,customer_id,order_value,@total_customer_spending as total_spending 
from orders where customer_id = 757;
select @total_customer_spending as total_spending;

-- ------------------------------------------------------------------------------

/*
8. Automatically set loyalty points to 0 if NULL on insert.
	Hint: apply triggers using before insert
*/

select * from customers;

delimiter //
create trigger zero_loyalty_points before insert on customers for each row
begin
if new.loyalty_points is null then set new.loyalty_points = 0;
end if;
end //
delimiter ;
show triggers;

-- Let’s create a customer with ID 5001 and insert a row with all values as NULL.
insert into customers values 
(5001,null,null,null,null,null,null,null,null,null);
select customer_id,loyalty_points from customers 
where customer_id = 5001;
-- ----------------------------------------------------------------------------

/*
9. After a new order is inserted, deduct quantity from product stock.
	Hint1 : apply triggers using after insert(Insert event)
	Hint2: In the concept of triggers, when an event is inserted using an AFTER INSERT trigger, 
	the corresponding data should be updated in the secondary table.
*/

-- primary table
select * from orders;
-- secondary table
select * from products;

delimiter //
create trigger stock_update after insert on orders for each row
begin
update products set stock_quantity = (stock_quantity - new.quantity) 
where product_id = new.product_id;
end //
delimiter ;

-- Inserting a new row to test if it works
-- Using customer_id = 1, product_id = 1, order_id = 5001, quantity = 2
-- Checking the stock_quantity for product_id = 1

select product_id,stock_quantity from products where product_id = 1;	
-- Stock: 368 - should be 366 after insert

insert into orders value 
(5001,1,1,'2025-01-21','Shipped',2,0.20,4.32,'Credit card',999.99);
select * from orders where order_id =5001;

-- now lets check products
select product_id,stock_quantity from products 
where product_id = 1; -- yay :-) 366

show triggers;

update products set stock_quantity = 368 where product_id = 1;

-- ---------------------------------------------------------------



