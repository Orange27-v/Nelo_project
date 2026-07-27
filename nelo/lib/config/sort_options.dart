class SortOption {
  final String label;
  final String value;

  SortOption({required this.label, required this.value});
}

final List<SortOption> sortOptions = [
  SortOption(label: 'Date Created (Newest First)', value: 'date_created_desc'),
  SortOption(label: 'Date Created (Oldest First)', value: 'date_created_asc'),
  SortOption(label: 'Alphabetical (A - Z)', value: 'alphabetical_asc'),
  SortOption(label: 'Alphabetical (Z - A)', value: 'alphabetical_desc'),
  SortOption(label: 'Goal Amount (Low to High)', value: 'goal_amount_asc'),
  SortOption(label: 'Goal Amount (High to Low)', value: 'goal_amount_desc'),
  SortOption(label: 'Deadline (Soonest to Latest)', value: 'deadline_asc'),
  SortOption(label: 'Deadline (Latest to Soonest)', value: 'deadline_desc'),
];
