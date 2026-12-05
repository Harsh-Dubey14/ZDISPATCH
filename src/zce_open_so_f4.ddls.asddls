@EndUserText.label: 'Sales Order F4 Help'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_OPEN_ORDER_F4'

define root custom entity ZCE_OPEN_SO_F4
{
  key SalesOrder : vbeln_va;
      Customer   : kunnr;
      CustomerName : abap.char(80);
}
