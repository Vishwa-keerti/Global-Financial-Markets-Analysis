--creating the table 

CREATE TABLE market_data (
    date DATE NOT NULL,
    market VARCHAR(30) NOT NULL,
    price NUMERIC(14, 4) NOT NULL,
    open NUMERIC(14, 4) NOT NULL,
    high NUMERIC(14, 4) NOT NULL,
    low NUMERIC(14, 4) NOT NULL,
    change_pct NUMERIC(10, 4) NOT NULL,

    PRIMARY KEY (date, market),

    CHECK (price > 0),
    CHECK (open > 0),
    CHECK (high > 0),
    CHECK (low > 0),
    CHECK (high >= low)
);

select count(*) as total_records from market_data ;

--understanding data 
select *  from market_data limit 10 ;
select * from market_data where to_char(date , 'YYYY') = '2016' order by date 

--number of records per market 
select market , count(*) as total_records from market_data group by market ;

--checking for invalid price
select * from market_data where price <=0 or open <= 0 or high <= 0 or low<= 0 or high < low ;

--Which market has experienced the greatest percentage increase over the period covered by the dataset?
with market_start as ( select distinct on (market) market , date as start_date , price as start_price 
from market_data order by market , date ),
     market_end as (select distinct on (market) market , date as end_date , price as end_price  
from market_data order by market , date desc)
select s.market , s.start_date , e.end_date , round(s.start_price ,2) as start_price , round(e.end_price,2) as end_price , 
round((e.end_price - s.start_price)/s.start_price*100 , 2) as total_change_pct from market_start s join market_end e 
on s.market = e.market order by total_change_pct ;
--Gold experienced the greatest percentage increase (194.42%) over the period covered by the dataset
--Brent oil shows least percentage change (9.77%)
--others Nifty 50 (69.57%) , Nikkei 225 (93.32) , S&P 500 (117.2%)

-- daily returns 
create or replace view market_returns as 
with daily_prices as (select market , date , price , lag(price) over (partition by market order by date ) as previous_price 
    from market_data )
	select market , date , price , previous_price , round((price-previous_price)/previous_price*100 ,2) as daily_return_pct from daily_prices ;
	
select * from market_returns where market = 'Gold' limit 10 ;

--Which months had the highest and lowest average daily returns for each market?
with cte as (select market , date_trunc('month' , date) as month , avg(daily_return_pct) as avg_return  
 from market_returns group by market , month ),
        cte1 as ( select market , month ,avg_return , row_number()over(partition by market order by avg_return) as low_pct ,
row_number()over(partition by market order by avg_return desc) as highest_pct from cte)
select market , month , avg_return from cte1 where low_pct =1 or highest_pct =1 

--market volatility 
select market , count(daily_return_pct) as observations , round(stddev_samp(daily_return_pct),4) as daily_volatility_pct , round(stddev_samp(daily_return_pct) * sqrt(252)::numeric,4)
as annualize_volatility_pct from market_returns group by market order by annualize_volatility_pct desc ;
--Brent oil was most volatile followed by Nikkei 225 while Nifty 50 was least volatile 

--Which market suffered the biggest fall from its previous peak?
-- Running peak: the highest price observed up to that date.
-- Drawdown: how far the current price is below that running peak.
-- Maximum drawdown: the most negative drawdown across the entire period.
with running_peaks as ( select market , date ,price  , 
                         round(max(price) over(partition by market order by date rows between unbounded preceding 
						   and current row ), 2) as running_peak from  market_data ) ,
	drawdown as (select market , price , date , running_peak , (price-running_peak)::numeric/running_peak*100 as drawdown_pct 
	             from running_peaks )
	select market , min(drawdown_pct ) as max_drawdown from drawdown group by market 

--How did each market perform in each year?
with year_date as ( select market , date_trunc('Year' , date) as year , price , date  from market_data ),
      f_and_l_price as (select market , year , price , row_number() over(partition by market ,year order by date) as inc_rank ,
                       row_number() over(partition by market ,year order by date desc) as dec_rank from year_date)
	select market , year , max(case when inc_rank =1 then price end) as first_price , max(case when dec_rank =1 then price end ) as last_price ,
	round((max(case when inc_rank =1 then price end )-max(case when dec_rank =1 then price end)/max(case when dec_rank =1 then price end)*100),2)
	as price_change_pct from f_and_l_price group by market, year order by market , year 


--Identify the biggest daily movements
-- The date of the highest positive daily return.
-- The highest positive daily return.
-- The date of the lowest daily return.
-- The lowest daily return.

select * from market_returns ;
with cte as (select market , date , daily_return_pct , row_number() over(partition by market order by daily_return_pct desc) as dec_return_pct ,
              row_number() over(partition by market order by daily_return_pct ) as inc_return_pct 
			  from market_returns where daily_return_pct is not null)
   select market , max(case when dec_return_pct = 1 then date end) as max_return_date ,
                      max(case when dec_return_pct = 1 then daily_return_pct end )
                 as max_return_pct, max(case when inc_return_pct = 1 then date end) as min_return_date ,
                 max(case when inc_return_pct = 1 then daily_return_pct end) as min_return_pct from cte 
		            group by market 

--Rolling 30-observation volatility
-- calculate -
-- Market
-- Date
-- Daily return
-- Rolling 30-observation standard deviation of daily returns
select market , date , daily_return_pct , stddev_samp(daily_return_pct) 
                                          over (partition by market order by date rows between 29 preceding and current row )
       as volatility_last_30_day from market_returns 

--calculate the largest peak-to-trough percentage decline for each market.
select * from market_data 
with running_peak as (select market , date , price , max(price) 
over (partition by market order by date rows between unbounded preceding and current row) as r_peak from market_data),
drawdowns as (select market , date , price ,r_peak , round((price-r_peak)/r_peak*100 , 3) as pct_decline from running_peak )
select market , min(pct_decline) as max_drawdown_pct from drawdowns group by market order by max_drawdown_pct

--Correlation between markets
--Do Gold and NIFTY 50 move together, or do they tend to move in opposite directions
-- Calculate the correlation between daily returns of:
-- - Gold and NIFTY 50
 
with gold as ( select date , market , daily_return_pct from market_returns where market = 'Gold' and daily_return_pct is not null),
     Nifty as ( select date , market , daily_return_pct from market_returns where market = 'NIFTY 50' and daily_return_pct is not null)
select corr(g.daily_return_pct , n.daily_return_pct) as corr_gold_nifty from gold g join Nifty n on 
g.date = n.date


--Rank markets by monthly performance
select * from market_data 
with cte as (select date ,date_trunc('Month' , date) as month ,market , price , row_number() over (partition by market ,date_trunc('Month' , date)  order by date) as first_price ,
            row_number() over (partition by market ,date_trunc('Month' , date) order by date desc) as last_price from market_data),
f_and_l_price as (select month , market , max(case when first_price= 1 then price end) as f_price ,max(case when last_price = 1 then price end ) as l_price 
from cte group by month , market order by month),
 monthly_perf as(select  month ,
			market , to_char(month ,'YYYY') as year ,round((l_price-f_price)/f_price*100 , 3) as monthly_perf from f_and_l_price)
select to_char(month ,'Month') as month, year , market , monthly_perf , row_number() over(partition by year , month order by monthly_perf desc) as rank 
            from monthly_perf   rank 
			 