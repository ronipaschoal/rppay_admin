import '../../../../core/crud/crud_cubit.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../../domain/repositories/drawer_items_repository.dart';

class DrawerItemsCubit extends CrudCubit<DrawerItemEntity> {
  DrawerItemsCubit({required DrawerItemsRepository repository, super.onChanged})
    : super(
        repository: repository,
        withActive: (item, active) => item.copyWith(active: active),
      );
}
