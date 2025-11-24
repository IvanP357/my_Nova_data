CREATE TABLE user_events (
    user_id UInt32,
    event_type String,
    points_spent UInt32,
    event_time Date
) ENGINE = MergeTree()
ORDER BY (event_time, user_id)
TTL event_time + INTERVAL 30 DAY;



CREATE TABLE user_daily_agg(
	event_date Date,
	event_type String,
	uniq_users_state AggregateFunction(uniq, UInt32),
	points_spent_state AggregateFunction(sum, UInt32),
	action_count_state AggregateFunction(count)
	)	
ENGINE = AggregatingMergeTree()
ORDER BY (event_date, event_type)
TTL event_date + INTERVAL 180 DAY;


CREATE MATERIALIZED VIEW mv_user_daily_agg
TO user_daily_agg
AS
SELECT
    toDate(event_time) AS event_date,
    event_type,
    uniqState(user_id) AS uniq_users_state,
    sumState(points_spent) AS points_spent_state,
    countState() AS action_count_state
FROM user_events
GROUP BY event_time, event_type;

INSERT INTO user_events VALUES
(1, 'login', 0, now() - INTERVAL 10 DAY),
(2, 'signup', 0, now() - INTERVAL 10 DAY),
(3, 'login', 0, now() - INTERVAL 10 DAY),
(1, 'login', 0, now() - INTERVAL 7 DAY),
(2, 'login', 0, now() - INTERVAL 7 DAY),
(3, 'purchase', 30, now() - INTERVAL 7 DAY),
(1, 'purchase', 50, now() - INTERVAL 5 DAY),
(2, 'logout', 0, now() - INTERVAL 5 DAY),
(4, 'login', 0, now() - INTERVAL 5 DAY),
(1, 'login', 0, now() - INTERVAL 3 DAY),
(3, 'purchase', 70, now() - INTERVAL 3 DAY),
(5, 'signup', 0, now() - INTERVAL 3 DAY),
(2, 'purchase', 20, now() - INTERVAL 1 DAY),
(4, 'logout', 0, now() - INTERVAL 1 DAY),
(5, 'login', 0, now() - INTERVAL 1 DAY),
(1, 'purchase', 25, now()),
(2, 'login', 0, now()),
(3, 'logout', 0, now()),
(6, 'signup', 0, now()),
(6, 'purchase', 100, now());


SELECT
    event_date,
    event_type,
    uniqMerge(uniq_users_state) AS unique_users,
    sumMerge(points_spent_state) AS total_spent,
    countMerge(action_count_state) AS total_actions
FROM user_daily_agg
GROUP BY event_date, event_type
ORDER BY event_date;




WITH c AS (SELECT a.event_time event_time, count(a.event_type) AS t_cnt
			FROM user_events a
			LEFT JOIN user_events b 
			ON ((b.event_time  - a.event_time) BETWEEN 0 AND 7) AND a.user_id = b.user_id
			GROUP BY a.event_time),
a AS (SELECT a.user_id  user_id, a.event_time event_time, count(b.event_type ) e_cnt 
		FROM user_events a
		LEFT JOIN user_events b 
		ON ((b.event_time  - a.event_time) BETWEEN 0 AND 7) AND a.user_id = b.user_id   --a.event_time > b.event_time - interval 7 DAY
		GROUP BY a.user_id, a.event_time 
		ORDER BY a.user_id, a.event_time)
SELECT user_id, event_time, round(e_cnt/t_cnt * 100, 2)
FROM a
JOIN c 
ON a.event_time  = c.event_time 




