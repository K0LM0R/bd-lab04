"""Консольний застосунок: CRUD для гостей та бронювань готелю."""
import sys, datetime
from db import query
def show(rows):
    if not rows: print("(порожньо)"); return
    cols=list(rows[0].keys()); print(" | ".join(cols))
    for r in rows: print(" | ".join(str(r[c]) for c in cols))
def menu():
    print("=== Бронювання готелів ===\n1. Список гостей\n2. Додати гостя\n3. Оновити телефон гостя\n4. Видалити гостя\n5. Вільні номери\n6. Створити бронювання\n7. Скасувати бронювання\n8. Усі бронювання\n0. Вихід")
def run(choices):
    it=iter(choices)
    def ask(p):
        v=next(it); print(f"{p}{v}"); return v
    while True:
        menu(); ch=ask("Вибір: ")
        try:
            if ch=="1": show(query("SELECT guest_id,full_name,email,phone FROM guests ORDER BY guest_id"))
            elif ch=="2": query("INSERT INTO guests(full_name,email,phone) VALUES(%s,%s,%s)",(ask("ПІБ: "),ask("Email: "),ask("Телефон: ")),False); print("Гостя додано")
            elif ch=="3": query("UPDATE guests SET phone=%s WHERE guest_id=%s",(ask("Новий телефон: "),ask("ID гостя: ")),False); print("Оновлено")
            elif ch=="4": query("DELETE FROM guests WHERE guest_id=%s",(ask("ID гостя: "),),False); print("Видалено")
            elif ch=="5": show(query("SELECT * FROM find_free_rooms(%s,%s,%s)",(ask("Місто: "),ask("Заїзд (РРРР-ММ-ДД): "),ask("Виїзд: "))))
            elif ch=="6": print("Створено бронювання №",query("SELECT create_booking(%s,%s,%s,%s) AS id",(ask("ID гостя: "),ask("ID номера: "),ask("Заїзд: "),ask("Виїзд: ")))[0]["id"])
            elif ch=="7": query("SELECT cancel_booking(%s)",(ask("ID бронювання: "),),False); print("Скасовано")
            elif ch=="8": show(query("SELECT * FROM v_booking_details ORDER BY booking_id DESC LIMIT 8"))
            elif ch=="0": print("До побачення!"); return
        except Exception as e: print("Помилка:", str(e).split("\n")[0])
        print()
if __name__=="__main__":
    run(sys.argv[1:] if len(sys.argv)>1 else iter(lambda:input(),None))
