import '../../../../core/crud/api_crud_repository.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../../domain/repositories/drawer_items_repository.dart';
import '../models/drawer_item_model.dart';

class DrawerItemsRepositoryImpl extends ApiCrudRepository<DrawerItemEntity>
    implements DrawerItemsRepository {
  DrawerItemsRepositoryImpl({required super.api})
    : super(
        resource: 'drawer-items',
        fromJson: DrawerItemModel.fromJson,
        toJson: DrawerItemModel.toJson,
      );
}
