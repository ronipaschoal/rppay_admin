import '../../../../core/crud/api_crud_repository.dart';
import '../../domain/entities/menu_entity.dart';
import '../../domain/repositories/menus_repository.dart';
import '../models/menu_model.dart';

class MenusRepositoryImpl extends ApiCrudRepository<MenuEntity>
    implements MenusRepository {
  MenusRepositoryImpl({required super.api})
    : super(
        resource: 'menus',
        fromJson: MenuModel.fromJson,
        toJson: MenuModel.toJson,
      );
}
