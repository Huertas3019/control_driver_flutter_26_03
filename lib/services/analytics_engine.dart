import 'package:myapp/models/income_model.dart';
import 'package:myapp/models/expense_model.dart';
import 'package:intl/intl.dart';

class AnalyticsEngine {
  
  static String getBestDaysText(List<Income> incomes) {
    if (incomes.isEmpty) return "No hay datos suficientes para calcular tus mejores días.";

    // Group by weekday (1 = Monday, ..., 7 = Sunday)
    Map<int, double> earningsByDay = {};
    Map<int, int> countByDay = {};

    for (var income in incomes) {
      if (!income.isCompleted) continue; // Only count completed shifts
      
      int weekday = income.date.weekday;
      double earning = (income.subtotalEarning ?? 0.0) + (income.extraEarning ?? 0.0);
      
      earningsByDay.update(weekday, (value) => value + earning, ifAbsent: () => earning);
      countByDay.update(weekday, (value) => value + 1, ifAbsent: () => 1);
    }

    if (earningsByDay.isEmpty) return "Aún no tienes turnos completados.";

    // Calculate average per weekday
    Map<int, double> averageByDay = {};
    earningsByDay.forEach((day, total) {
      averageByDay[day] = total / countByDay[day]!;
    });

    // Sort by highest average
    var sortedDays = averageByDay.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Get top 2 days
    List<String> topDayNames = [];
    for (int i = 0; i < sortedDays.length && i < 2; i++) {
      topDayNames.add(_getWeekdayName(sortedDays[i].key));
    }

    if (topDayNames.length == 1) {
      return "El día en el que generas mayores ganancias en promedio es el ${topDayNames.first}.";
    }

    return "Los días que más dinero sacas en promedio por jornada son los ${topDayNames[0]} y ${topDayNames[1]}.";
  }

  static String getBestWeeksText(List<Income> incomes) {
    if (incomes.isEmpty) return "No hay datos suficientes para calcular tus mejores semanas.";

    // Group by week of month (1 to 4/5)
    Map<int, double> earningsByWeek = {};
    Map<int, int> countByWeek = {};

    for (var income in incomes) {
      if (!income.isCompleted) continue;
      
      int weekOfMonth = _getWeekOfMonth(income.date);
      double earning = (income.subtotalEarning ?? 0.0) + (income.extraEarning ?? 0.0);
      
      earningsByWeek.update(weekOfMonth, (value) => value + earning, ifAbsent: () => earning);
      countByWeek.update(weekOfMonth, (value) => value + 1, ifAbsent: () => 1);
    }

    if (earningsByWeek.isEmpty) return "Aún no tienes turnos completados.";

    // Calculate average
    Map<int, double> averageByWeek = {};
    earningsByWeek.forEach((week, total) {
      averageByWeek[week] = total / countByWeek[week]!;
    });

    var sortedWeeks = averageByWeek.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    List<String> topWeeks = [];
    for (int i = 0; i < sortedWeeks.length && i < 2; i++) {
      topWeeks.add(_getWeekName(sortedWeeks[i].key));
    }

    if (topWeeks.length == 1) {
      return "La mejor semana para trabajar (con mayor promedio de ganancias) suele ser la ${topWeeks.first} semana del mes.";
    }

    return "Las mejores semanas para trabajar (de acuerdo a los días trabajados) son la ${topWeeks[0]} y ${topWeeks[1]} semana de cada mes.";
  }

  static String getBestMonthsText(List<Income> incomes) {
    if (incomes.isEmpty) return "No hay datos suficientes para calcular tus mejores meses.";

    // Group by month
    Map<int, double> earningsByMonth = {};
    Map<int, int> countByMonth = {};

    for (var income in incomes) {
      if (!income.isCompleted) continue;
      
      int month = income.date.month;
      double earning = (income.subtotalEarning ?? 0.0) + (income.extraEarning ?? 0.0);
      
      earningsByMonth.update(month, (value) => value + earning, ifAbsent: () => earning);
      countByMonth.update(month, (value) => value + 1, ifAbsent: () => 1);
    }

    if (earningsByMonth.isEmpty) return "Aún no tienes turnos completados.";

    Map<int, double> averageByMonth = {};
    earningsByMonth.forEach((month, total) {
      averageByMonth[month] = total / countByMonth[month]!;
    });

    var sortedMonths = averageByMonth.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    List<String> topMonths = [];
    for (int i = 0; i < sortedMonths.length && i < 2; i++) {
      topMonths.add(_getMonthName(sortedMonths[i].key));
    }

    if (topMonths.length == 1) {
      return "Tu mejor mes históricamente es ${topMonths.first}.";
    }

    return "Los mejores meses para trabajar son ${topMonths[0]} y ${topMonths[1]}.";
  }

  // --- Helper Methods ---

  static int _getWeekOfMonth(DateTime date) {
    // A simple approximation: day of month divided by 7
    int day = date.day;
    if (day <= 7) return 1;
    if (day <= 14) return 2;
    if (day <= 21) return 3;
    if (day <= 28) return 4;
    return 5;
  }

  static String _getWeekdayName(int weekday) {
    switch (weekday) {
      case DateTime.monday: return "lunes";
      case DateTime.tuesday: return "martes";
      case DateTime.wednesday: return "miércoles";
      case DateTime.thursday: return "jueves";
      case DateTime.friday: return "viernes";
      case DateTime.saturday: return "sábados";
      case DateTime.sunday: return "domingos";
      default: return "";
    }
  }

  static String _getWeekName(int week) {
    switch (week) {
      case 1: return "primera";
      case 2: return "segunda";
      case 3: return "tercera";
      case 4: return "cuarta";
      case 5: return "quinta";
      default: return "";
    }
  }

  static String _getMonthName(int month) {
    switch (month) {
      case 1: return "enero";
      case 2: return "febrero";
      case 3: return "marzo";
      case 4: return "abril";
      case 5: return "mayo";
      case 6: return "junio";
      case 7: return "julio";
      case 8: return "agosto";
      case 9: return "septiembre";
      case 10: return "octubre";
      case 11: return "noviembre";
      case 12: return "diciembre";
      default: return "";
    }
  }
}
