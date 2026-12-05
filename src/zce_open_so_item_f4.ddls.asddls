@EndUserText.label: 'Sales Order Item F4 Help'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_OPEN_ORDER_F4'

define root custom entity ZCE_OPEN_SO_ITEM_F4
{
  key SalesOrder     : vbeln_va;
  key SalesOrderItem : posnr_va;
      Material       : matnr;
      MaterialDesc   : abap.char(80);
      Plant          : werks_d;
}
