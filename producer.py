# producer_pg_to_kafka.py
import psycopg2
from kafka import KafkaProducer
import json
import time

producer = KafkaProducer(
    bootstrap_servers='localhost:9092',
    value_serializer=lambda v: json.dumps(v).encode('utf-8')
)

conn = psycopg2.connect(
    dbname="test_db", user="admin", password="admin", host="localhost", port=4555
)
cursor = conn.cursor()

cursor.execute(""" 
            SELECT id, user_name, event, extract(epoch FROM time) 
            FROM user_event
            WHERE sent_to_kafka IS FALSE 
""")
rows = cursor.fetchall()
print('Отправили:')

for row in rows:
    data = {
        "id": row[0],
        "user": row[1],
        "event": row[2],
        "timestamp": float(row[3])
    }
    producer.send("user_events", value=data)
    print('Отправили:', data)

    cursor.execute(f"""
    UPDATE user_event SET sent_to_kafka = TRUE WHERE id = {row[0]}
    """)
    conn.commit()


