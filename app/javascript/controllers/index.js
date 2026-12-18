import { application } from "controllers/application"
import mobileNavController from "controllers/mobile_nav_controller"
import adminWineSelectionController from "controllers/admin_wine_selection_controller"
import adminDatePickerController from "controllers/admin_date_picker_controller"
import themeController from "controllers/theme_controller"

application.register("mobile-nav", mobileNavController)
application.register("admin-wine-selection", adminWineSelectionController)
application.register("admin-date-picker", adminDatePickerController)
application.register("theme", themeController)
