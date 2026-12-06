from flask import Flask, render_template, request, redirect, flash, url_for
from db import query
import datetime, re
app=Flask(__name__); app.secret_key="dev"
@app.route("/")
def index():
    return render_template("index.html", stats=query("SELECT * FROM v_hotel_revenue ORDER BY revenue DESC"),
        top_types=query("SELECT t.type_name, COUNT(*) AS n FROM bookings b JOIN rooms r USING(room_id) JOIN room_types t USING(type_id) WHERE b.status<>'cancelled' GROUP BY t.type_name ORDER BY n DESC LIMIT 5"),
        monthly=query("SELECT to_char(check_in,'YYYY-MM') AS month, COUNT(*) AS bookings, SUM(total_price) AS revenue FROM bookings WHERE status<>'cancelled' GROUP BY 1 ORDER BY 1"),
        by_method=query("SELECT method, COUNT(*) AS n, SUM(amount) AS total FROM payments GROUP BY method ORDER BY total DESC"))
@app.route("/guests", methods=["GET","POST"])
def guests():
    if request.method=="POST":
        name,email,phone=[request.form.get(k,"").strip() for k in ("full_name","email","phone")]
        if len(name)<3: flash("ПІБ має містити щонайменше 3 символи")
        elif not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$",email): flash("Некоректний email")
        else:
            try: query("INSERT INTO guests(full_name,email,phone) VALUES(%s,%s,%s)",(name,email,phone),False); flash("Гостя додано ✔")
            except Exception: flash("Гість з таким email вже існує")
        return redirect(url_for("guests"))
    return render_template("guests.html", guests=query("SELECT * FROM guests ORDER BY guest_id"))
@app.route("/bookings", methods=["GET","POST"])
def bookings():
    if request.method=="POST":
        try:
            cin,cout=[datetime.date.fromisoformat(request.form[k]) for k in ("check_in","check_out")]
            if cout<=cin: raise ValueError("Дата виїзду має бути пізнішою за дату заїзду")
            query("SELECT create_booking(%s,%s,%s,%s)",(request.form["guest_id"],request.form["room_id"],cin,cout),False); flash("Бронювання створено ✔")
        except Exception as e: flash("Помилка: "+str(e).split("\n")[0])
        return redirect(url_for("bookings"))
    return render_template("bookings.html", rows=query("SELECT * FROM v_booking_details ORDER BY booking_id DESC LIMIT 15"),
        guests=query("SELECT guest_id,full_name FROM guests ORDER BY full_name"),
        rooms=query("SELECT r.room_id, h.name||' / №'||r.room_number||' ('||t.type_name||')' AS label FROM rooms r JOIN hotels h USING(hotel_id) JOIN room_types t USING(type_id) ORDER BY h.name, r.room_number"))
@app.route("/cancel/<int:bid>", methods=["POST"])
def cancel(bid):
    try: query("SELECT cancel_booking(%s)",(bid,),False); flash("Бронювання скасовано")
    except Exception as e: flash(str(e).split("\n")[0])
    return redirect(url_for("bookings"))
if __name__=="__main__": app.run(port=5000)
