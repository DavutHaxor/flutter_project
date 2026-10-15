// ============================================================
// 🗂 CATEGORY MODEL
// ============================================================
class Category {
  final String id;
  final String name;
  final String emoji;
  const Category(this.id, this.name, this.emoji);
}

const categories = [
  Category('ai', 'AI & ML', '🤖'),
  Category('mobile', 'Mobile', '📱'),
  Category('web', 'Web Dev', '🌐'),
  Category('security', 'Security', '🔒'),
  Category('hardware', 'Hardware', '💻'),
  Category('startups', 'Startups', '🚀'),
  Category('opensource', 'Open Source', '🐧'),
  Category('devops', 'DevOps', '🛠️'),
];
