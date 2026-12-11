/// Імена маршрутів застосунку.
abstract final class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const projects = '/projects';
  static const rooms = '/rooms';
  static const tasks = '/tasks';
  static const spendings = '/spendings';
  static const profile = '/profile';

  // Перегляд та створення/редагування об'єктів. Аргумент маршруту — id
  // об'єкта (для форми `null` означає створення нового запису).
  static const projectDetails = '/projects/details';
  static const projectForm = '/projects/form';
  static const roomForm = '/rooms/form';
  static const taskForm = '/tasks/form';
  static const expenseForm = '/spendings/form';
}
