import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

const List<Milestone> libraryMilestones = [
  Milestone(
    id: 'fics_1',
    title: 'First Fiction',
    description: 'Added your first fic to the shelf.',
    icon: M3EIcons.auto_stories_outlined,
    metric: MilestoneMetric.totalFicCount,
    target: 1,
  ),
  Milestone(
    id: 'shelf_25',
    title: 'Respectable Shelf',
    description: '25 fics in your library.',
    icon: M3EIcons.shelves,
    metric: MilestoneMetric.totalFicCount,
    target: 25,
  ),
  Milestone(
    id: 'shelf_100',
    title: 'Triple Digits',
    description: '100 fics in your library.',
    icon: M3EIcons.library_books_outlined,
    metric: MilestoneMetric.totalFicCount,
    target: 100,
  ),
  Milestone(
    id: 'shelf_250',
    title: 'The Hoarder',
    description: '250 fics in your library.',
    icon: M3EIcons.inventory_2_outlined,
    metric: MilestoneMetric.totalFicCount,
    target: 250,
  ),
  Milestone(
    id: 'shelf_500',
    title: 'Completionist',
    description: '500 fics in your library.',
    icon: M3EIcons.museum_outlined,
    metric: MilestoneMetric.totalFicCount,
    target: 500,
    isHidden: true,
  ),
];
