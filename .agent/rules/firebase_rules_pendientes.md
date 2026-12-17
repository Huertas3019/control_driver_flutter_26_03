# Pendiente obligatorio de Firebase / Firestore Rules (control_driver_flutter_26_03)

Al trabajar en este proyecto, recordar siempre este pendiente para dejarlo profesional:

1. **Actualizar `firestore.rules` para `expenses`:**
   - Actualmente `firestore.rules` (`validExpense`) exige `odometer` (`int >= 0`) como campo obligatorio en **todos** los gastos.
   - En la UI (`lib/screens/expenses/expenses_screen.dart`), las categorías **`Seguro`** e **`Impuestos`** solo muestran **Monto** y **Descripción** (y temporalmente envían `odometer: 0` por detrás para cumplir con la regla actual).
   - **Acción pendiente cuando despleguemos reglas en Firebase:**
     - Hacer `odometer` opcional (o permitir `null` / `>= 0`) en `firestore.rules` y `Expense` cuando `type` sea `'seguro'` o `'impuestos'`.
     - Actualizar también `firestore_rules_test/firestore.rules.test.js` para cubrir gastos de `Seguro` e `Impuestos` sin `odometer`.
     - Desplegar las reglas nuevas con `firebase deploy --only firestore:rules` en el proyecto `control-driver-flutter-26-03`.
