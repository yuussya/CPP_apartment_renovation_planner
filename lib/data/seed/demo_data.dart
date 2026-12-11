import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/data/models/room.dart';

/// Набір демонстраційних даних. Ідентифікатори фіксовані й мають префікс
/// [idPrefix], тому повторне завантаження не створює дублікатів, а демо-записи
/// можна видалити окремо від власних даних користувача.
class DemoData {
  const DemoData({
    required this.projects,
    required this.rooms,
    required this.tasks,
    required this.expenses,
  });

  static const idPrefix = 'demo-';

  static bool isDemoId(String id) => id.startsWith(idPrefix);

  final List<Project> projects;
  final List<Room> rooms;
  final List<RenovationTask> tasks;
  final List<Expense> expenses;

  /// Дати рахуються відносно [now], щоб дашборд завжди мав і прострочені,
  /// і найближчі завдання.
  factory DemoData.build(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    DateTime day(int offset) => today.add(Duration(days: offset));

    const kitchen = 'demo-project-kitchen';
    const bathroom = 'demo-project-bathroom';
    const living = 'demo-project-living';
    const bedroom = 'demo-project-bedroom';

    RenovationTask task(
      String id,
      String title,
      String project,
      String? room,
      TaskStatus status,
      TaskPriority priority,
      int dueOffset, [
      String notes = '',
    ]) {
      return RenovationTask(
        id: 'demo-task-$id',
        title: title,
        projectId: project,
        roomId: room == null ? null : 'demo-room-$room',
        status: status,
        priority: priority,
        dueDate: day(dueOffset),
        notes: notes,
      );
    }

    Expense expense(
      String id,
      String title,
      ExpenseCategory category,
      double amount,
      int dateOffset,
      String project, [
      String notes = '',
    ]) {
      return Expense(
        id: 'demo-expense-$id',
        title: title,
        category: category,
        amount: amount,
        date: day(dateOffset),
        projectId: project,
        notes: notes,
      );
    }

    return DemoData(
      projects: const [
        Project(
          id: kitchen,
          title: 'Kitchen Remodel',
          budget: 12000,
          status: ProjectStatus.inProgress,
          description: 'New cabinets, quartz countertop, backsplash and lighting.',
        ),
        Project(
          id: bathroom,
          title: 'Master Bathroom',
          budget: 8500,
          status: ProjectStatus.inProgress,
          description: 'Waterproofing, floor tiles, walk-in shower and new vanity.',
        ),
        Project(
          id: living,
          title: 'Living Room Refresh',
          budget: 5200,
          status: ProjectStatus.inProgress,
          description: 'Fresh paint, refinished parquet, new lighting and curtains.',
        ),
        Project(
          id: bedroom,
          title: 'Guest Bedroom',
          budget: 3000,
          status: ProjectStatus.planned,
          description: 'Layout planning and built-in wardrobe for the guest room.',
        ),
      ],
      rooms: const [
        Room(
          id: 'demo-room-kitchen',
          name: 'Kitchen',
          type: RoomType.kitchen,
          areaM2: 14.5,
          projectId: kitchen,
          notes: 'Gas stove stays in place, water outlet moves 40 cm left.',
        ),
        Room(
          id: 'demo-room-bathroom',
          name: 'Master Bathroom',
          type: RoomType.bathroom,
          areaM2: 8.2,
          projectId: bathroom,
          notes: 'Heated floor, ventilation duct needs replacing.',
        ),
        Room(
          id: 'demo-room-living',
          name: 'Living Room',
          type: RoomType.livingRoom,
          areaM2: 24,
          projectId: living,
        ),
        Room(
          id: 'demo-room-hallway',
          name: 'Hallway',
          type: RoomType.hallway,
          areaM2: 6.5,
          projectId: living,
          notes: 'Repaint together with the living room.',
        ),
        Room(
          id: 'demo-room-guest',
          name: 'Guest Bedroom',
          type: RoomType.bedroom,
          areaM2: 12.8,
          projectId: bedroom,
        ),
        Room(
          id: 'demo-room-balcony',
          name: 'Balcony',
          type: RoomType.other,
          areaM2: 4.5,
          notes: 'Glazing is planned for next spring.',
        ),
      ],
      tasks: [
        task('demolition', 'Demolish old cabinets', kitchen, 'kitchen',
            TaskStatus.done, TaskPriority.high, -20),
        task('plumbing', 'Plumbing rough-in', kitchen, 'kitchen',
            TaskStatus.done, TaskPriority.high, -12),
        task('wiring', 'Electrical rewiring', kitchen, 'kitchen',
            TaskStatus.done, TaskPriority.medium, -6),
        task('cabinets', 'Install kitchen cabinets', kitchen, 'kitchen',
            TaskStatus.inProgress, TaskPriority.high, 3,
            'Delivery confirmed, two installers booked.'),
        task('hardware', 'Order cabinet hardware', kitchen, 'kitchen',
            TaskStatus.todo, TaskPriority.low, 7),
        task('backsplash', 'Install backsplash tiles', kitchen, 'kitchen',
            TaskStatus.todo, TaskPriority.medium, 12),
        task('waterproof', 'Apply waterproofing', bathroom, 'bathroom',
            TaskStatus.done, TaskPriority.high, -9),
        task('floor-tiles', 'Install bathroom floor tiles', bathroom,
            'bathroom', TaskStatus.inProgress, TaskPriority.high, 2),
        task('vanity', 'Choose vanity and mirror', bathroom, 'bathroom',
            TaskStatus.todo, TaskPriority.medium, 5),
        task('shower-glass', 'Install shower glass', bathroom, 'bathroom',
            TaskStatus.todo, TaskPriority.medium, 14),
        task('paint', 'Paint living room walls', living, 'living',
            TaskStatus.done, TaskPriority.medium, -4),
        task('parquet', 'Refinish parquet', living, 'living', TaskStatus.done,
            TaskPriority.medium, -8),
        task('floor-samples', 'Approve floor samples', living, 'living',
            TaskStatus.inProgress, TaskPriority.medium, 0),
        task('lighting', 'Finalize lighting fixtures', living, 'living',
            TaskStatus.todo, TaskPriority.low, 6),
        task('curtains', 'Hang curtains', living, 'living', TaskStatus.todo,
            TaskPriority.low, 10),
        task('hallway-paint', 'Repaint hallway', living, 'hallway',
            TaskStatus.todo, TaskPriority.low, 9),
        task('measure', 'Measure guest room and plan layout', bedroom,
            'guest', TaskStatus.todo, TaskPriority.medium, 20),
        task('wardrobe', 'Choose built-in wardrobe', bedroom, 'guest',
            TaskStatus.todo, TaskPriority.low, 25),
      ],
      expenses: [
        expense('cabinets', 'Kitchen cabinets set', ExpenseCategory.furniture,
            3200, -18, kitchen, 'Supplier: KitchenPro, invoice #2041'),
        expense('countertop', 'Quartz countertop', ExpenseCategory.materials,
            1850.5, -10, kitchen),
        expense('plumber', 'Plumber work', ExpenseCategory.labor, 780, -12,
            kitchen),
        expense('electrician', 'Electrician work', ExpenseCategory.labor, 640,
            -6, kitchen),
        expense('backsplash', 'Backsplash tiles', ExpenseCategory.materials,
            420, -3, kitchen),
        expense('waste', 'Waste removal container', ExpenseCategory.other, 180,
            -19, kitchen),
        expense('bath-tiles', 'Bathroom floor tiles', ExpenseCategory.materials,
            960, -5, bathroom),
        expense('waterproof', 'Waterproofing materials',
            ExpenseCategory.materials, 310, -9, bathroom),
        expense('paint', 'Paint and rollers', ExpenseCategory.materials, 275,
            -4, living),
        expense('sofa', 'Living room sofa', ExpenseCategory.furniture, 1490, -2,
            living),
      ],
    );
  }
}
