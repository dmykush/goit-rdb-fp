
-- ФІНАЛЬНИЙ ПРОЄКТ: PANDEMIC DATABASE


-- ЗАВДАННЯ 1: Створення схеми
CREATE DATABASE IF NOT EXISTS pandemic CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pandemic;

-- Після цього імпорт infectious_cases.csv через Import Wizard

-- Перевірка імпорту
SELECT COUNT(*) AS total_records FROM infectious_cases;


-- ЗАВДАННЯ 2: Нормалізація до 3NF

-- Таблиця 1: Entities
CREATE TABLE entities (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity_name VARCHAR(255) NOT NULL,
    code VARCHAR(10),
    UNIQUE KEY unique_entity_code (entity_name, code)
) ENGINE=InnoDB;

INSERT INTO entities (entity_name, code)
SELECT DISTINCT Entity, Code FROM infectious_cases
WHERE Entity IS NOT NULL AND Entity != ''
ORDER BY Entity;

-- Таблиця 2: Normalized data
CREATE TABLE infectious_cases_normalized (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity_id INT NOT NULL,
    year INT NOT NULL,
    number_yaws VARCHAR(50),
    polio_cases VARCHAR(50),
    cases_guinea_worm VARCHAR(50),
    number_rabies VARCHAR(50),
    number_malaria VARCHAR(50),
    number_hiv VARCHAR(50),
    number_tuberculosis VARCHAR(50),
    number_smallpox VARCHAR(50),
    number_cholera_cases VARCHAR(50),
    FOREIGN KEY (entity_id) REFERENCES entities(id),
    INDEX idx_entity_year (entity_id, year)
) ENGINE=InnoDB;

INSERT INTO infectious_cases_normalized (
    entity_id, year, number_yaws, polio_cases, cases_guinea_worm,
    number_rabies, number_malaria, number_hiv, number_tuberculosis,
    number_smallpox, number_cholera_cases
)
SELECT 
    e.id, ic.Year,
    NULLIF(ic.Number_yaws, ''), NULLIF(ic.polio_cases, ''),
    NULLIF(ic.cases_guinea_worm, ''), NULLIF(ic.Number_rabies, ''),
    NULLIF(ic.Number_malaria, ''), NULLIF(ic.Number_hiv, ''),
    NULLIF(ic.Number_tuberculosis, ''), NULLIF(ic.Number_smallpox, ''),
    NULLIF(ic.Number_cholera_cases, '')
FROM infectious_cases ic
JOIN entities e ON ic.Entity = e.entity_name 
    AND (ic.Code = e.code OR (ic.Code IS NULL AND e.code IS NULL));


-- ЗАВДАННЯ 3: Аналіз Number_rabies

SELECT 
    e.entity_name, e.code,
    AVG(CAST(icn.number_rabies AS DECIMAL(15,6))) AS avg_rabies,
    MIN(CAST(icn.number_rabies AS DECIMAL(15,6))) AS min_rabies,
    MAX(CAST(icn.number_rabies AS DECIMAL(15,6))) AS max_rabies,
    SUM(CAST(icn.number_rabies AS DECIMAL(15,6))) AS sum_rabies
FROM infectious_cases_normalized icn
JOIN entities e ON icn.entity_id = e.id
WHERE icn.number_rabies IS NOT NULL AND icn.number_rabies != ''
GROUP BY e.entity_name, e.code
ORDER BY avg_rabies DESC
LIMIT 10;


-- ЗАВДАННЯ 4: Різниця років

SELECT 
    Entity, Code, Year,
    MAKEDATE(Year, 1) AS year_start_date,
    CURDATE() AS cur_date,
    YEAR(CURDATE()) - Year AS years_difference
FROM infectious_cases
WHERE Year IS NOT NULL
LIMIT 20;


-- ЗАВДАННЯ 5: Функції

-- Функція 1: Різниця років
DROP FUNCTION IF EXISTS calculate_years_difference;
DELIMITER $$
CREATE FUNCTION calculate_years_difference(input_year INT)
RETURNS INT DETERMINISTIC NO SQL
BEGIN
    IF input_year IS NULL OR input_year < 1900 OR input_year > YEAR(CURDATE()) THEN
        RETURN NULL;
    END IF;
    RETURN YEAR(CURDATE()) - input_year;
END$$
DELIMITER ;

-- Застосування
SELECT Entity, Year, calculate_years_difference(Year) AS years_ago
FROM infectious_cases LIMIT 20;


-- Функція 2: Захворювання за період
DROP FUNCTION IF EXISTS calculate_disease_rate;
DELIMITER $$
CREATE FUNCTION calculate_disease_rate(yearly_cases FLOAT, period_divisor INT)
RETURNS FLOAT DETERMINISTIC NO SQL
BEGIN
    IF yearly_cases IS NULL OR period_divisor IS NULL OR period_divisor = 0 THEN
        RETURN NULL;
    END IF;
    RETURN yearly_cases / period_divisor;
END$$
DELIMITER ;

-- Застосування
SELECT 
    Entity, Year,
    CAST(Number_rabies AS FLOAT) AS yearly,
    calculate_disease_rate(CAST(Number_rabies AS FLOAT), 12) AS monthly
FROM infectious_cases
WHERE Number_rabies IS NOT NULL AND Number_rabies != ''
LIMIT 20;
