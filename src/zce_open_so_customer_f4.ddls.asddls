@EndUserText.label: 'Customer F4 Help'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_OPEN_ORDER_F4'


define root custom entity ZCE_OPEN_SO_CUSTOMER_F4
{
  key Customer     : kunnr;
      CustomerName : abap.char(80);
}
