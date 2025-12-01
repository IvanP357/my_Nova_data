from pymongo import MongoClient
from datetime import datetime, timedelta
import json


def archive_inactive_users():
    # Подключение к MongoDB
    client = MongoClient("mongodb://localhost:27017/")
    db = client["my_database"]
    collection = db["user_events"]
    archived_collection = db["archived_users"]

    # Текущая дата
    today = datetime.now()

    # Расчет граничных дат
    registration_cutoff = today - timedelta(days=30)
    activity_cutoff = today - timedelta(days=14)

    print(f"Дата выполнения архивации: {today.strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"Регистрация до: {registration_cutoff.strftime('%Y-%m-%d')}")
    print(f"Активность до: {activity_cutoff.strftime('%Y-%m-%d')}")

    pipeline = [
        {
            "$group": {
                "_id": "$user_id",
                "last_activity": {"$max": "$event_time"},
                "registration_date": {"$first": "$user_info.registration_date"},
                "email": {"$first": "$user_info.email"},
                "all_events": {"$push": "$$ROOT"}
            }
        },
        {
            "$match": {
                "registration_date": {"$lt": registration_cutoff},
                "last_activity": {"$lt": activity_cutoff}
            }
        }
    ]

    users_to_archive = list(collection.aggregate(pipeline))

    if not users_to_archive:
        print("Нет пользователей для архивации")
        client.close()
        return

    archived_user_ids = [user["_id"] for user in users_to_archive]

    # Архивируем пользователей
    archived_documents = []
    for user in users_to_archive:
        archived_doc = {
            "user_id": user["_id"],
            "email": user["email"],
            "original_registration_date": user["registration_date"],
            "last_activity_date": user["last_activity"],
            "archived_date": today,
            "events_count": len(user["all_events"]),
            "events": user["all_events"]
        }
        archived_documents.append(archived_doc)

    # Вставляем в архивную коллекцию
    if archived_documents:
        archived_collection.insert_many(archived_documents)

    # Удаляем архивированных пользователей из основной коллекции
    delete_result = collection.delete_many({"user_id": {"$in": archived_user_ids}})
    print(f"Удалено документов из основной коллекции: {delete_result.deleted_count}")

    # Формируем отчет
    report = {
        "date": today.strftime("%Y-%m-%d"),
        "archived_users_count": len(archived_user_ids),
        "archived_user_ids": archived_user_ids
    }

    # Сохраняем отчет в JSON файл
    filename = f"{today.strftime('%Y-%m-%d')}.json"
    with open(filename, 'w', encoding='utf-8') as f:
        json.dump(report, f, ensure_ascii=False, indent=2)

    print(f"Отчет сохранен в файл: {filename}")

    # Закрываем подключение
    client.close()

    return report


archive_inactive_users()
