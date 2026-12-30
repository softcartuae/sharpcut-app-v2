import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:sharp_cut/data/interceptors/auth_interceptor.dart';
import 'package:sharp_cut/data/local_storage/token_storage.dart';
import 'package:sharp_cut/data/local_storage/url_storage.dart';

class ApiClient {
  static const String apiVersion = 'v3';
  static const String apiPath = 'api/$apiVersion/';
  static String productionBaseUrl = "https://app.sharpcutae.com/$apiPath";
  static String developmentBaseUrl = "https://saloon.softcart.io/$apiPath";
  static String baseUrl = developmentBaseUrl;

  static final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
    ),
  )..interceptors.add(AuthInterceptor(GetIt.instance<TokenStorage>()));

  static Future<void> init() async {
    log("Base URL: $baseUrl");
    final urlStorage = UrlStorage();
    final details = await urlStorage.getConnectionDetails();
    final ip = details['ip'];
    final port = details['port'];

    if (ip != null && ip.isNotEmpty && port != null && port.isNotEmpty) {
      baseUrl = "http://$ip:$port/$apiPath";
    } else {
      baseUrl = developmentBaseUrl;
    }
    dio.options.baseUrl = baseUrl;
  }

  static Future<void> setConnectionDetails(String ip, String port) async {
    baseUrl = "http://$ip:$port/$apiPath";
    dio.options.baseUrl = baseUrl;
    final urlStorage = UrlStorage();
    await urlStorage.saveConnectionDetails(ip, port);
  }

  static Future<void> resetToDefault() async {
    baseUrl = developmentBaseUrl;
    dio.options.baseUrl = baseUrl;
    final urlStorage = UrlStorage();
    await urlStorage.clearConnectionDetails();
  }

  //POST API ENDPOINTS
  static final loginApi = "login";
  static final logoutApi = "logout";
  static final userExpensePostApi = "users/expenses";
  static final branchExpensePostApi = "branch-expenses";
  static final bookingsPostApi = "bookings";
  static final transactionsSyncPOSTapi = "transactions/sync";
  static final transactionsSyncCompleteApi = "transactions/sync/complete";
  static final resetUserPasswordapi = "reset-password";
  static final resetAdminPasswordapi = "reset-admin-password";
  static final branchAdminLoginapi = "branch-admin-login";
  static final invoiceSettingsPOSTApi = "invoice-settings";
  static final slotBookingChairApi = "transactions/book-slot";
  static final cancelBookingApi = "transactions/cancel";
  static final validatePassword = "users/validate-password";
  static final validatePasswordAdminUser = "branch-admins/validate-password";
  static final saveBookingApi = "transactions/save-booking";
  static final settlePayment = "transactions/settle-payment";
  static final quickPayment = "transactions/quick-payment";
  static final reSettlementPayment = "transactions/payment";
  static final updatePaymentMode = "transactions/payment";
  static final chairsSyncApi = "chairs/sync";
  static final serviceCategoriesSyncApi = "service-categories/sync";
  static final servicesSyncApi = "services/sync";
  static final usersAdminSyncApi = "users/admin/sync";
  static final usersStaffSyncApi = "users/staff/sync";
  static final cashRegistersSyncApi = "cash-registers/sync";
  static final cashRegistersSyncCompleteApi = "cash-registers/sync/complete";
  static final pusherNotifyApi = "bookings/offline";

  // GET API ENDPOINTS
  static final userExpenseGETapi = "users/expenses";
  static final branchExpenseGETapi = "branch-expenses";
  static final transactionsGETApi = "transactions";
  static final authentcatedUserApi = "branch";
  static final chairsApi = "chairs";
  static final serviceCategoriesApi = "service-categories";
  static final servicesApi = "services";
  static final invoiceSettingsApi = "invoice-settings";
  static final branchadminsApi = "branch-admins";
  static final serviceByCategorieId = "services";
  static final allUsers = "users";
  static final resetPasswordUsers = "reset-password/users";
  static final quickReportapi = 'transactions/report';
  static final cashRegistersGetApi = "cash-registers";
  static final cashRegisterCheckApi = "cash-registers/check";
  static final openCashRegisterApi = "cash-registers/open";
  static final closeCashRegisterApi = "cash-registers/close";
  static final searchinvoiceApi = 'transactions/search';
  static final getTotalSalesForCloseCashRegisterApi =
      "cash-registers/sales-total";
  static final printerSettingsApi = "settings";
  static final cashRegisterLastSalesApi = "cash-registers/print-last-report";
  static final printerListApi = "printers/list";
  static final printInvoiceApi = "print/invoice";
  static final printQuickReportApi = "print/transaction-report";
  static final printCashRegisterApi = "print/cash-register-report";
  static final versionApi = "version";
}
