--Логировать все изменения пользователей (name, email, role)
--Хранить аудит изменений в отдельной таблице
--Раз в день экспортировать только свежие изменения в CSV

select *
from information_schema.triggers t 

delete from users_audit 
where  id = 2

select *
from users_audit ua 

select *
from users

insert into users 
values (default, 'Billy', 'BillyEmail@gmail.com', 'analyst', default) --developer

update users
set role = 'Developer'
where id = 1

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name TEXT,
    email TEXT,
    role TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE users_audit (
    id SERIAL PRIMARY KEY,
    user_id INTEGER,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by TEXT,
    field_changed TEXT,
    old_value TEXT, 
    new_value TEXT
);

--- I. Логирования изменений по трем полям.
--- name
CREATE OR REPLACE TRIGGER trigger_log_user_update_name
	BEFORE UPDATE of name on users --of a_val on a
	FOR EACH ROW
EXECUTE FUNCTION log_user_update_name();

CREATE OR REPLACE FUNCTION log_user_update_name() RETURNS TRIGGER AS $$
BEGIN	
    INSERT INTO users_audit
    VALUES (DEFAULT, OLD.id, NOW(), current_user, 'name', OLD.name, NEW.name);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

--- email
create or replace TRIGGER trigger_log_user_update_email
	BEFORE UPDATE of email on users --of a_val on a
	FOR EACH ROW
EXECUTE FUNCTION log_user_update_email();

CREATE OR REPLACE FUNCTION log_user_update_email() RETURNS TRIGGER AS $$
BEGIN	
    INSERT INTO users_audit
    VALUES (DEFAULT, OLD.id, NOW(), current_user, 'email', OLD.email, NEW.email);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

--- role
CREATE OR REPLACE TRIGGER trigger_log_user_update_role
	BEFORE UPDATE of role on users --of a_val on a
	FOR EACH ROW
EXECUTE FUNCTION log_user_update_role();

CREATE OR REPLACE FUNCTION log_user_update_role() RETURNS TRIGGER AS $$
BEGIN	
    INSERT INTO users_audit
    VALUES (DEFAULT, OLD.id, NOW(), current_user, 'role', OLD.role, NEW.role);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

drop function inc_users_audit() 


--- II. Функция, которая будет доставать только свежие данные (за вчерашний день).
CREATE OR REPLACE FUNCTION inc_users_audit2() 
RETURNS TABLE(
    id int,
    user_id INTEGER,
    changed_at TIMESTAMP,
    changed_by TEXT,
    field_changed TEXT,
    old_value TEXT, 
    new_value TEXT
) AS $$
DECLARE
    csv_file_path TEXT;
    query_text TEXT;
BEGIN
    select '/tmp/users_audit_export_' || NOW()::date::text || '.csv'
	into csv_file_path;
    
    select '
        COPY (
            SELECT id, user_id, changed_at, changed_by, field_changed, old_value, new_value
            FROM users_audit 
            WHERE changed_at::date = NOW()::date
        ) TO ''' || csv_file_path || ''' WITH CSV HEADER'
	into query_text;   


    EXECUTE query_text;
END;    
$$ LANGUAGE plpgsql;


--SELECT count(*) FROM inc_users_audit2()


CREATE EXTENSION IF NOT EXISTS pg_cron;

SELECT cron.schedule(
    'inc_users_audit2_export', 
    '0 3 * * *',                 
    'SELECT * FROM inc_users_audit2();' 
);









select *
from inc_users_audit()


select 
from information_schema

--	id SERIAL PRIMARY KEY,
--    user_id INTEGER,
--    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
--    changed_by TEXT,
--    field_changed TEXT,
--    old_value TEXT, 
--    new_value TEXT











