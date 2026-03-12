create database final_project;
SET SQL_SAFE_UPDATES = 0;
UPDATE customer SET Gender = NULL WHERE Gender = '';
UPDATE customer SET Age = NULL WHERE Age = '';
ALTER TABLE customer modify AGE INT NULL;

select * from Transactions;

create table Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products decimal(10,3),
Sum_payment decimal(10,2));

load data infile "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS (1).csv"
into table Transactions
fields terminated by ','
lines terminated by  '\n'
IGNORE 1 ROWS;

SHOW variables LIKE 'secure_file_priv';

#Задание 1 список клиентов с непрерывной историей за год, то есть каждый месяц на 
#регулярной основе без пропусков за указанный годовой период, средний чек за период с 
#01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, количество всех операций по 
#клиенту за период;информацию в разрезе месяцев:

SELECT
    t.ID_client AS Id_client,
    t.Id_check,
    DATE(t.date_new) AS check_date,
    SUM(t.Sum_payment) AS check_amount
FROM transactions t
WHERE DATE(t.date_new) >= '2015-06-01'
  AND DATE(t.date_new) < '2016-06-01'
GROUP BY
    t.ID_client,
    t.Id_check,
    DATE(t.date_new);
    
#Задание 2 средняя сумма чека в месяц;
WITH checks AS (
    SELECT
        t.ID_client,
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        SUM(t.Sum_payment) AS check_amount
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        t.ID_client,
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m')
)

SELECT
    month,
    ROUND(AVG(check_amount),2) AS avg_check_month
FROM checks
GROUP BY month
ORDER BY month;

#Задание 2 среднее количество операций в месяц;
WITH checks AS (
    SELECT
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m') AS month
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m')
),
monthly_operations AS (
    SELECT
        month,
        COUNT(Id_check) AS operations_per_month
    FROM checks
    GROUP BY month
)

SELECT
    ROUND(AVG(operations_per_month),2) AS avg_operations_per_month
FROM monthly_operations;

#Задание 2 среднее количество клиентов, которые совершали операции;
WITH monthly_clients AS (
    SELECT
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        COUNT(DISTINCT t.ID_client) AS clients_per_month
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
)

SELECT
    ROUND(AVG(clients_per_month),2) AS avg_clients_per_month
FROM monthly_clients;

#Задание 2 долю от общего количества операций за год и долю в месяц от общей суммы операций;
WITH checks AS (
    SELECT
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        SUM(t.Sum_payment) AS check_amount
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        t.Id_check,
        DATE_FORMAT(t.date_new, '%Y-%m')
),

monthly_stats AS (
    SELECT
        month,
        COUNT(Id_check) AS operations_month,
        SUM(check_amount) AS amount_month
    FROM checks
    GROUP BY month
),

year_stats AS (
    SELECT
        COUNT(Id_check) AS operations_year,
        SUM(check_amount) AS amount_year
    FROM checks
)

SELECT
    m.month,
    m.operations_month,
    ROUND(m.operations_month * 100.0 / y.operations_year, 2) AS operations_share_year_pct,
    ROUND(m.amount_month, 2) AS amount_month,
    ROUND(m.amount_month * 100.0 / y.amount_year, 2) AS amount_share_year_pct
FROM monthly_stats m
CROSS JOIN year_stats y
ORDER BY m.month;

#Задание 2 свывести % соотношение M/F/NA в каждом месяце с их долей затрат;
WITH monthly_client_amount AS (
    SELECT
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        t.ID_client,
        SUM(t.Sum_payment) AS client_amount
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        DATE_FORMAT(t.date_new, '%Y-%m'),
        t.ID_client
),

client_gender AS (
    SELECT
        mca.month,
        mca.ID_client,
        CASE
            WHEN TRIM(c.Gender) = 'M' THEN 'M'
            WHEN TRIM(c.Gender) = 'F' THEN 'F'
            ELSE 'NA'
        END AS gender_group,
        mca.client_amount
    FROM monthly_client_amount mca
    LEFT JOIN customer c
        ON mca.ID_client = c.Id_client
),

gender_month_stats AS (
    SELECT
        month,
        gender_group,
        COUNT(DISTINCT ID_client) AS clients_count,
        SUM(client_amount) AS total_amount
    FROM client_gender
    GROUP BY
        month,
        gender_group
),

month_totals AS (
    SELECT
        month,
        SUM(clients_count) AS total_clients_month,
        SUM(total_amount) AS total_amount_month
    FROM gender_month_stats
    GROUP BY month
)

SELECT
    gms.month,
    gms.gender_group,
    gms.clients_count,
    ROUND(gms.clients_count * 100.0 / mt.total_clients_month, 2) AS clients_pct,
    ROUND(gms.total_amount, 2) AS total_amount,
    ROUND(gms.total_amount * 100.0 / mt.total_amount_month, 2) AS spend_pct
FROM gender_month_stats gms
JOIN month_totals mt
    ON gms.month = mt.month
ORDER BY
    gms.month,
    FIELD(gms.gender_group, 'M', 'F', 'NA');
    
    #Задание 3 возрастные группы клиентов с шагом 10 лет и отдельно 
    #клиентов, у которых нет данной информации, с параметрами сумма и количество операций 
    #за весь период, и поквартально - средние показатели и %.
    WITH checks AS (
    SELECT
        t.ID_client,
        t.Id_check,
        t.date_new,
        SUM(t.Sum_payment) AS check_amount
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        t.ID_client,
        t.Id_check,
        t.date_new
),

base AS (
    SELECT
        c.ID_client,
        c.Id_check,
        c.date_new,
        c.check_amount,
        CASE
            WHEN cu.Age IS NULL THEN 'NA'
            WHEN cu.Age < 10 THEN '0-9'
            WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
            WHEN cu.Age BETWEEN 70 AND 79 THEN '70-79'
            WHEN cu.Age BETWEEN 80 AND 89 THEN '80-89'
            ELSE '90+'
        END AS age_group
    FROM checks c
    LEFT JOIN customer cu
        ON c.ID_client = cu.Id_client
)

SELECT
    age_group,
    COUNT(DISTINCT ID_client) AS clients_count,
    COUNT(DISTINCT Id_check) AS operations_count,
    ROUND(SUM(check_amount), 2) AS total_amount
FROM base
GROUP BY age_group
ORDER BY
    CASE
        WHEN age_group = '0-9' THEN 1
        WHEN age_group = '10-19' THEN 2
        WHEN age_group = '20-29' THEN 3
        WHEN age_group = '30-39' THEN 4
        WHEN age_group = '40-49' THEN 5
        WHEN age_group = '50-59' THEN 6
        WHEN age_group = '60-69' THEN 7
        WHEN age_group = '70-79' THEN 8
        WHEN age_group = '80-89' THEN 9
        WHEN age_group = '90+' THEN 10
        ELSE 11
    END;
    
    
    WITH checks AS (
    SELECT
        t.ID_client,
        t.Id_check,
        t.date_new,
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter_name,
        SUM(t.Sum_payment) AS check_amount
    FROM transactions t
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        t.ID_client,
        t.Id_check,
        t.date_new,
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new))
),

base AS (
    SELECT
        c.ID_client,
        c.Id_check,
        c.date_new,
        c.quarter_name,
        c.check_amount,
        CASE
            WHEN cu.Age IS NULL THEN 'NA'
            WHEN cu.Age < 10 THEN '0-9'
            WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
            WHEN cu.Age BETWEEN 70 AND 79 THEN '70-79'
            WHEN cu.Age BETWEEN 80 AND 89 THEN '80-89'
            ELSE '90+'
        END AS age_group
    FROM checks c
    LEFT JOIN customer cu
        ON c.ID_client = cu.Id_client
),

quarter_group_stats AS (
    SELECT
        quarter_name,
        age_group,
        COUNT(DISTINCT ID_client) AS clients_count,
        COUNT(DISTINCT Id_check) AS operations_count,
        ROUND(SUM(check_amount), 2) AS total_amount,
        ROUND(AVG(check_amount), 2) AS avg_check
    FROM base
    GROUP BY
        quarter_name,
        age_group
),

quarter_group_client_ops AS (
    SELECT
        quarter_name,
        age_group,
        ID_client,
        COUNT(DISTINCT Id_check) AS ops_per_client
    FROM base
    GROUP BY
        quarter_name,
        age_group,
        ID_client
),

avg_ops_per_client AS (
    SELECT
        quarter_name,
        age_group,
        ROUND(AVG(ops_per_client), 2) AS avg_operations_per_client
    FROM quarter_group_client_ops
    GROUP BY
        quarter_name,
        age_group
),

quarter_totals AS (
    SELECT
        quarter_name,
        SUM(total_amount) AS quarter_amount_total,
        SUM(operations_count) AS quarter_operations_total
    FROM quarter_group_stats
    GROUP BY quarter_name
)

SELECT
    qgs.quarter_name,
    qgs.age_group,
    qgs.clients_count,
    qgs.operations_count,
    qgs.total_amount,
    qgs.avg_check,
    aopc.avg_operations_per_client,
    ROUND(qgs.total_amount * 100.0 / qt.quarter_amount_total, 2) AS amount_pct_in_quarter,
    ROUND(qgs.operations_count * 100.0 / qt.quarter_operations_total, 2) AS operations_pct_in_quarter
FROM quarter_group_stats qgs
LEFT JOIN avg_ops_per_client aopc
    ON qgs.quarter_name = aopc.quarter_name
   AND qgs.age_group = aopc.age_group
LEFT JOIN quarter_totals qt
    ON qgs.quarter_name = qt.quarter_name
ORDER BY
    qgs.quarter_name,
    CASE
        WHEN qgs.age_group = '0-9' THEN 1
        WHEN qgs.age_group = '10-19' THEN 2
        WHEN qgs.age_group = '20-29' THEN 3
        WHEN qgs.age_group = '30-39' THEN 4
        WHEN qgs.age_group = '40-49' THEN 5
        WHEN qgs.age_group = '50-59' THEN 6
        WHEN qgs.age_group = '60-69' THEN 7
        WHEN qgs.age_group = '70-79' THEN 8
        WHEN qgs.age_group = '80-89' THEN 9
        WHEN qgs.age_group = '90+' THEN 10
        ELSE 11
    END;