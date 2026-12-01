enum Permission {
  userView('PERM_USER_VIEW'),
  userCreate('PERM_USER_CREATE'),
  userUpdate('PERM_USER_UPDATE'),
  userDelete('PERM_USER_DELETE'),

  customerView('PERM_CUSTOMER_VIEW'),
  customerCreate('PERM_CUSTOMER_CREATE'),
  customerUpdate('PERM_CUSTOMER_UPDATE'),
  customerDelete('PERM_CUSTOMER_DELETE'),

  orderView('PERM_ORDER_VIEW'),
  orderViewOwn('PERM_ORDER_VIEW_OWN'),
  orderCreate('PERM_ORDER_CREATE'),
  orderUpdate('PERM_ORDER_UPDATE'),
  orderDelete('PERM_ORDER_DELETE'),

  paymentView('PERM_PAYMENT_VIEW'),
  paymentRecord('PERM_PAYMENT_RECORD'),

  materialTypeView('PERM_MATERIAL_TYPE_VIEW'),
  materialTypeCreate('PERM_MATERIAL_TYPE_CREATE'),
  materialTypeUpdate('PERM_MATERIAL_TYPE_UPDATE'),
  materialTypeDelete('PERM_MATERIAL_TYPE_DELETE'),

  unitView('PERM_UNIT_VIEW'),
  unitCreate('PERM_UNIT_CREATE'),
  unitUpdate('PERM_UNIT_UPDATE'),
  unitDelete('PERM_UNIT_DELETE'),

  rawMaterialView('PERM_RAW_MATERIAL_VIEW'),
  rawMaterialCreate('PERM_RAW_MATERIAL_CREATE'),
  rawMaterialUpdate('PERM_RAW_MATERIAL_UPDATE'),
  rawMaterialDelete('PERM_RAW_MATERIAL_DELETE'),

  supplierView('PERM_SUPPLIER_VIEW'),
  supplierCreate('PERM_SUPPLIER_CREATE'),
  supplierUpdate('PERM_SUPPLIER_UPDATE'),
  supplierDelete('PERM_SUPPLIER_DELETE'),

  purchaseView('PERM_PURCHASE_VIEW'),
  purchaseCreate('PERM_PURCHASE_CREATE'),
  purchaseDelete('PERM_PURCHASE_DELETE'),

  stockView('PERM_STOCK_VIEW'),
  stockRecord('PERM_STOCK_RECORD'),

  productView('PERM_PRODUCT_VIEW'),
  productCreate('PERM_PRODUCT_CREATE'),
  productUpdate('PERM_PRODUCT_UPDATE'),
  productDelete('PERM_PRODUCT_DELETE'),

  productionView('PERM_PRODUCTION_VIEW'),
  productionCreate('PERM_PRODUCTION_CREATE'),
  productionDelete('PERM_PRODUCTION_DELETE'),

  salaryTypeView('PERM_SALARY_TYPE_VIEW'),
  salaryTypeCreate('PERM_SALARY_TYPE_CREATE'),
  salaryTypeUpdate('PERM_SALARY_TYPE_UPDATE'),
  salaryTypeDelete('PERM_SALARY_TYPE_DELETE'),
  salaryView('PERM_SALARY_VIEW'),
  salaryAssign('PERM_SALARY_ASSIGN'),
  salaryPay('PERM_SALARY_PAY'),

  expenseCategoryView('PERM_EXPENSE_CATEGORY_VIEW'),
  expenseCategoryCreate('PERM_EXPENSE_CATEGORY_CREATE'),
  expenseCategoryUpdate('PERM_EXPENSE_CATEGORY_UPDATE'),
  expenseCategoryDelete('PERM_EXPENSE_CATEGORY_DELETE'),
  expenditureView('PERM_EXPENDITURE_VIEW'),
  expenditureRecord('PERM_EXPENDITURE_RECORD'),
  expenditureDelete('PERM_EXPENDITURE_DELETE'),

  employeeView('PERM_EMPLOYEE_VIEW'),
  employeeCreate('PERM_EMPLOYEE_CREATE'),
  employeeUpdate('PERM_EMPLOYEE_UPDATE'),
  employeeDelete('PERM_EMPLOYEE_DELETE'),

  driverView('PERM_DRIVER_VIEW'),
  driverCreate('PERM_DRIVER_CREATE'),
  driverUpdate('PERM_DRIVER_UPDATE'),
  driverDelete('PERM_DRIVER_DELETE'),

  dashboardView('PERM_DASHBOARD_VIEW'),
  reportView('PERM_REPORT_VIEW');

  final String value;
  const Permission(this.value);
}

/// Role → permissions map. Mirrors backend UserRoles.
const Map<String, Set<Permission>> kRolePermissions = {
  'BOSS': {...Permission.values},
  'ADMIN': {...Permission.values},
  'MANAGER': {
    Permission.customerView, Permission.customerCreate, Permission.customerUpdate, Permission.customerDelete,
    Permission.employeeView, Permission.employeeCreate, Permission.employeeUpdate, Permission.employeeDelete,
    Permission.driverView, Permission.driverCreate, Permission.driverUpdate, Permission.driverDelete,
    Permission.materialTypeView, Permission.materialTypeCreate, Permission.materialTypeUpdate, Permission.materialTypeDelete,
    Permission.unitView, Permission.unitCreate, Permission.unitUpdate, Permission.unitDelete,
    Permission.rawMaterialView, Permission.rawMaterialCreate, Permission.rawMaterialUpdate, Permission.rawMaterialDelete,
    Permission.supplierView, Permission.supplierCreate, Permission.supplierUpdate, Permission.supplierDelete,
    Permission.purchaseView, Permission.purchaseCreate, Permission.purchaseDelete,
    Permission.stockView, Permission.stockRecord,
    Permission.productView, Permission.productCreate, Permission.productUpdate, Permission.productDelete,
    Permission.productionView, Permission.productionCreate, Permission.productionDelete,
    Permission.orderView, Permission.orderCreate, Permission.orderUpdate, Permission.orderDelete,
    Permission.paymentView, Permission.paymentRecord,
    Permission.salaryTypeView, Permission.salaryTypeCreate, Permission.salaryTypeUpdate, Permission.salaryTypeDelete,
    Permission.salaryView, Permission.salaryAssign, Permission.salaryPay,
    Permission.expenseCategoryView, Permission.expenseCategoryCreate, Permission.expenseCategoryUpdate, Permission.expenseCategoryDelete,
    Permission.expenditureView, Permission.expenditureRecord, Permission.expenditureDelete,
    Permission.dashboardView, Permission.reportView,
  },
  'SALESMAN': {
    Permission.customerView, Permission.customerCreate, Permission.customerUpdate,
    Permission.orderView, Permission.orderCreate, Permission.orderUpdate,
    Permission.paymentView, Permission.paymentRecord,
    Permission.productView, Permission.unitView,
    Permission.dashboardView,
  },
  'STOREKEEPER': {
    Permission.materialTypeView, Permission.materialTypeCreate, Permission.materialTypeUpdate,
    Permission.unitView, Permission.unitCreate, Permission.unitUpdate,
    Permission.rawMaterialView, Permission.rawMaterialCreate, Permission.rawMaterialUpdate,
    Permission.supplierView, Permission.supplierCreate, Permission.supplierUpdate,
    Permission.purchaseView, Permission.purchaseCreate,
    Permission.stockView, Permission.stockRecord,
    Permission.productView, Permission.productCreate, Permission.productUpdate,
    Permission.productionView, Permission.productionCreate,
    Permission.orderView,
    Permission.dashboardView,
  },
  'DRIVER': {Permission.orderViewOwn},
  'CUSTOMER': {Permission.orderViewOwn},
};
