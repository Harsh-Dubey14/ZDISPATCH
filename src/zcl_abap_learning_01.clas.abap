CLASS zcl_abap_learning_01 DEFINITION

  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    TYPES:
      BEGIN OF ty_employee,
        id         TYPE i,
        name       TYPE string,
        department TYPE string,
        salary     TYPE decfloat34,
        status     TYPE string,
      END OF ty_employee.

    TYPES tt_employee TYPE STANDARD TABLE OF ty_employee
      WITH EMPTY KEY.

    DATA mt_employees TYPE tt_employee.

    METHODS get_employee
      IMPORTING
        iv_id TYPE i
      RETURNING
        VALUE(rv_employee) TYPE ty_employee.

ENDCLASS.



CLASS ZCL_ABAP_LEARNING_01 IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    mt_employees = VALUE tt_employee(

      ( id = 1 name = 'Uday'  department = 'IT'
        salary = 75000  status = 'ACTIVE' )

      ( id = 2 name = 'Rahul' department = 'HR'
        salary = 50000  status = 'ACTIVE' )

      ( id = 3 name = 'Amit'  department = 'IT'
        salary = 120000 status = 'ACTIVE' )

      ( id = 4 name = 'John'  department = 'Sales'
        salary = 60000  status = 'INACTIVE' )

      ( id = 5 name = 'Mike'  department = 'IT'
        salary = 90000  status = 'ACTIVE' )

    ).

    DATA(ls_employee) = get_employee( 1 ).

    out->write( ls_employee ).

  ENDMETHOD.


  METHOD get_employee.

    rv_employee = VALUE #(
      mt_employees[ id = iv_id ] OPTIONAL
    ).

  ENDMETHOD.
ENDCLASS.
