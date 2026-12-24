import '../../../../core/crud/crud_cubit.dart';
import '../../domain/entities/menu_entity.dart';
import '../../domain/repositories/menus_repository.dart';

class MenusCubit extends CrudCubit<MenuEntity> {
  MenusCubit({required MenusRepository repository, super.onChanged})
    : super(
        repository: repository,
        withActive: (item, active) => item.copyWith(active: active),
      );
}
