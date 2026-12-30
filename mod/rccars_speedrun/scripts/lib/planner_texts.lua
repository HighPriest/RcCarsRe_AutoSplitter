-- The texts of the route planner, in the languages of the game's mods.

return {
  planner = {
    en = "Route planner", hu = "Útvonaltervező", ru = "План маршрута", pl = "Planer trasy",
  },
  step = {en = "Step", hu = "Lépés", ru = "Шаг", pl = "Krok"},
  route = {en = "Route", hu = "Útvonal", ru = "Маршрут", pl = "Trasa"},
  start = {en = "Start", hu = "Kezdés", ru = "Начало", pl = "Start"},
  newProfile = {en = "New profile", hu = "Új profil", ru = "Новый профиль", pl = "Nowy profil"},
  newChampionship = {
    en = "New championship", hu = "Új bajnokság", ru = "Новый чемпионат", pl = "Nowe mistrzostwa",
  },

  hits = {en = "Hits", hu = "Találat", ru = "Удары", pl = "Trafienia"},
  neededHits = {en = "Min.", hu = "Min.", ru = "Мин.", pl = "Min."},
  cash = {en = "Cash", hu = "Pénz", ru = "Деньги", pl = "Kasa"},
  points = {en = "Points", hu = "Pont", ru = "Очки", pl = "Punkty"},
  time = {en = "Time", hu = "Idő", ru = "Время", pl = "Czas"},

  addStep = {en = "Add step", hu = "Új lépés", ru = "Добавить", pl = "Dodaj krok"},
  changeStep = {en = "Change", hu = "Módosítás", ru = "Изменить", pl = "Zmień"},
  removeStep = {en = "Remove", hu = "Törlés", ru = "Удалить", pl = "Usuń"},
  moveUp = {en = "Move up", hu = "Feljebb", ru = "Выше", pl = "W górę"},
  moveDown = {en = "Move down", hu = "Lejjebb", ru = "Ниже", pl = "W dół"},
  markDone = {en = "Done", hu = "Kész", ru = "Готово", pl = "Zrobione"},
  markNotDone = {en = "Not done", hu = "Nincs kész", ru = "Не готово", pl = "Niezrobione"},
  clearRoute = {en = "Clear route", hu = "Kiürítés", ru = "Очистить", pl = "Wyczyść"},
  clearQuestion = {
    en = "Remove all steps of this route?", hu = "Törlöd az útvonal minden lépését?",
    ru = "Удалить все шаги маршрута?", pl = "Usunąć wszystkie kroki tej trasy?",
  },
  yes = {en = "Yes", hu = "Igen", ru = "Да", pl = "Tak"},
  no = {en = "No", hu = "Nem", ru = "Нет", pl = "Nie"},
  previousStep = {en = "Previous", hu = "Előző", ru = "Назад", pl = "Poprzedni"},
  nextStep = {en = "Next", hu = "Következő", ru = "Далее", pl = "Następny"},

  action = {en = "Action", hu = "Művelet", ru = "Действие", pl = "Czynność"},
  actions = {
    race = {en = "Race", hu = "Verseny", ru = "Гонка", pl = "Wyścig"},
    buyPart = {en = "Buy part", hu = "Alkatrész vétele", ru = "Купить деталь", pl = "Kup część"},
    sellPart = {
      en = "Sell part", hu = "Alkatrész eladása", ru = "Продать деталь", pl = "Sprzedaj część",
    },
    buyCar = {en = "Buy car", hu = "Autó vétele", ru = "Купить машину", pl = "Kup auto"},
    sellCar = {en = "Sell car", hu = "Autó eladása", ru = "Продать машину", pl = "Sprzedaj auto"},
  },
  buy = {en = "Buy", hu = "Vétel", ru = "Купить", pl = "Kup"},
  sell = {en = "Sell", hu = "Eladás", ru = "Продать", pl = "Sprzedaj"},
  car = {en = "Car", hu = "Autó", ru = "Машина", pl = "Auto"},
  -- As in the garage.
  carNames = {overkill = "Road Rage", buggy = "Tornado Buggy", hummer = "Warhammer"},
  event = {en = "Event", hu = "Verseny", ru = "Гонка", pl = "Zawody"},
  part = {en = "Part", hu = "Alkatrész", ru = "Деталь", pl = "Część"},
  parts = {
    booster = {en = "Booster", hu = "Turbó", ru = "Ускоритель", pl = "Dopalacz"},
    engine = {en = "Engine", hu = "Motor", ru = "Двигатель", pl = "Silnik"},
    tires = {en = "Tires", hu = "Gumi", ru = "Шины", pl = "Opony"},
  },
  place = {en = "Place", hu = "Helyezés", ru = "Место", pl = "Miejsce"},
  places = {
    {en = "1st", hu = "1.", ru = "1-е", pl = "1."},
    {en = "2nd", hu = "2.", ru = "2-е", pl = "2."},
    {en = "3rd", hu = "3.", ru = "3-е", pl = "3."},
  },
  lead = {en = "Lead", hu = "Előny", ru = "Отрыв", pl = "Przewaga"},
  secondsAhead = {
    en = "Lead in seconds", hu = "Előny (mp)", ru = "Отрыв, с", pl = "Przewaga (s)",
  },

  emptyRoute = {
    en = "Add the first step.", hu = "Add hozzá az első lépést.", ru = "Добавьте первый шаг.",
    pl = "Dodaj pierwszy krok.",
  },
  possible = {
    en = "The route works.", hu = "Az útvonal teljesíthető.", ru = "Маршрут выполним.",
    pl = "Trasa jest wykonalna.",
  },
  drivingTime = {
    en = "Driving time:", hu = "Vezetési idő:", ru = "Время в гонках:", pl = "Czas jazdy:",
  },
  now = {en = "Now:", hu = "Most:", ru = "Сейчас:", pl = "Teraz:"},
  planned = {en = "Plan:", hu = "Terv:", ru = "План:", pl = "Plan:"},
  blocked = {
    en = "an earlier step is not possible", hu = "egy korábbi lépés nem lehetséges",
    ru = "невозможен один из шагов до него", pl = "wcześniejszy krok nie jest możliwy",
  },
  enoughHits = {
    en = "Hits needed:", hu = "Kell találat:", ru = "Нужно ударов:", pl = "Potrzeba trafień:",
  },

  refusals = {
    points = {
      en = "not enough points", hu = "kevés a pont", ru = "не хватает очков",
      pl = "za mało punktów",
    },
    wins = {
      en = "every other event has to be won", hu = "minden más versenyt meg kell nyerni",
      ru = "нужны победы во всех других гонках", pl = "trzeba wygrać wszystkie inne zawody",
    },
    cash = {
      en = "not enough cash", hu = "kevés a pénz", ru = "не хватает денег",
      pl = "za mało pieniędzy",
    },
    car = {
      en = "you do not have this car", hu = "nincs meg ez az autó", ru = "этой машины нет",
      pl = "nie masz tego auta",
    },
  },
  refusalsByAction = {
    buyCar = {
      car = {
        en = "you already have this car", hu = "ez az autó már megvan",
        ru = "эта машина уже есть", pl = "masz już to auto",
      },
    },
    sellCar = {
      cash = {
        en = "you would be left without a car", hu = "autó nélkül maradnál",
        ru = "вы останетесь без машины", pl = "zostaniesz bez auta",
      },
    },
    buyPart = {
      level = {
        en = "there is no higher level", hu = "nincs magasabb szint", ru = "выше уровня нет",
        pl = "nie ma wyższego poziomu",
      },
    },
    sellPart = {
      level = {
        en = "there is nothing to sell", hu = "nincs mit eladni", ru = "продавать нечего",
        pl = "nie ma czego sprzedać",
      },
    },
  },
}
