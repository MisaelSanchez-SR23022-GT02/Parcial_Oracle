declare
   v_sal number;
begin
   select salario
     into v_sal
     from empleados
    where emp_id = 1001; -- La cláusula INTO estaba al final de la línea, lo cual es incorrecto, debe ir después de la lista de columnas que se están seleccionando.
   if v_sal > 3000 then
      dbms_output.put_line('Salario Alto');
   else
      dbms_output.put_line('Salario Estándar');
   end if;
exception
   when no_data_found then -- Hacía falta la palabra clave THEN antes de las acciones a ejecutar y el prefijo WHEN.
      dbms_output.put_line('Empleado no existe');
end;
/


declare
   cursor c_emp is
   select emp_id,
          apellido
     from empleados
    where dept_id = 20;
   v_id  empleados.emp_id%type;
   v_nom empleados.apellido%type;
begin
   open c_emp;
   fetch c_emp into
      v_id,
      v_nom; -- En esta parte del código hacía falta un FETCH antes de entrar al WHILE para que ya tenga un valor real con el que evaluar la condición.
   while c_emp%found loop
      begin
         update empleados
            set
            salario = salario * 1.10
          where emp_id = v_id;
         dbms_output.put_line('Procesado: ' || v_nom);
      exception
         when others then
            dbms_output.put_line('Error al actualizar: ' || sqlerrm); -- Esta función estaba escrita como SQL_ERRM (con guion bajo), la cual no existe en PL/SQL, provocando un error de compilación.
      end;
      fetch c_emp into
         v_id,
         v_nom;
   end loop;

   close c_emp;
end;
/


   SET SERVEROUTPUT ON;

create or replace function fn_calcular_bono (
   p_emp_id        in number,
   p_multiplicador in number
) return number is
   v_horas_totales number;
   v_bono          number;
begin
   select sum(horas_trabajadas)
     into v_horas_totales
     from tareas
    where emp_id = p_emp_id;

   if v_horas_totales is null then
      raise value_error;
   end if;
   v_bono := ( v_horas_totales * 10 ) * p_multiplicador;
   return v_bono;
exception
   when value_error then
      dbms_output.put_line('Suma es NULL (Empleado sin tareas). Retornando 0.');
      return 0;
   when others then
      dbms_output.put_line('Ocurrió otro error inesperado.');
      return null;
end fn_calcular_bono;
/

declare
   v_resultado1 number;
   v_resultado2 number;
begin
   v_resultado1 := fn_calcular_bono(
      1002,
      2
   );
   dbms_output.put_line('Bono Empleado 1002 (Con tareas): ' || v_resultado1);
   dbms_output.put_line('-------------------------------------------');
   v_resultado2 := fn_calcular_bono(
      9999,
      2
   );
   dbms_output.put_line('Bono Empleado 9999 (Sin tareas): ' || v_resultado2);
end;
/


   SET SERVEROUTPUT ON;

create or replace procedure sp_asignar_tarea (
   p_emp_id          in number,
   p_proy_id         in number,
   p_horas_estimadas in number
) is
   v_nueva_tarea_id number;
   v_existe_padre   number;
begin
   select count(*)
     into v_existe_padre
     from empleados
    where emp_id = p_emp_id;
   if v_existe_padre = 0 then
      raise no_data_found;
   end if;
   select count(*)
     into v_existe_padre
     from proyectos
    where proy_id = p_proy_id;
   if v_existe_padre = 0 then
      raise no_data_found;
   end if;
   select nvl(
      max(tarea_id),
      0
   ) + 1
     into v_nueva_tarea_id
     from tareas;

   insert into tareas (
      tarea_id,
      emp_id,
      proy_id,
      horas_trabajadas,
      estado_tarea
   ) values ( v_nueva_tarea_id,
              p_emp_id,
              p_proy_id,
              p_horas_estimadas,
              'Pendiente' );

   commit;
   dbms_output.put_line('Tarea #'
                        || v_nueva_tarea_id
                        || ' asignada con éxito al empleado ' || p_emp_id);
exception
   when no_data_found then
      dbms_output.put_line('Error de integridad: Empleado o Proyecto inexistente.');
   when dup_val_on_index then
      dbms_output.put_line('Error: El ID de la tarea ya existe en el índice (Llave primaria duplicada).');
   when others then
      dbms_output.put_line('Ocurrió un error inesperado: ' || sqlerrm);
end sp_asignar_tarea;
/

begin
   dbms_output.put_line('--- PRUEBA 1: Insertar caso exitoso ---');
   sp_asignar_tarea(
      1002,
      5001,
      25.5
   );
   dbms_output.put_line(chr(10) || '--- PRUEBA 2: Error de Integridad (Empleado no existe) ---');
   sp_asignar_tarea(
      9999,
      5001,
      10
   );
   dbms_output.put_line(chr(10) || '--- PRUEBA 3: Error de Integridad (Proyecto no existe) ---');
   sp_asignar_tarea(
      1002,
      8888,
      15
   );
end;
/



   SET SERVEROUTPUT ON;

declare
   e_sin_tareas exception;
   v_mensaje_ext varchar2(100) := 'Procesando revisión de proyectos...';
begin
   dbms_output.put_line(v_mensaje_ext);
   declare
      v_horas_totales number;
      v_proy_id       number := 5007;
   begin
      select sum(horas_trabajadas)
        into v_horas_totales
        from tareas
       where proy_id = v_proy_id;

      if nvl(
         v_horas_totales,
         0
      ) = 0 then
         raise e_sin_tareas;
      end if;
      dbms_output.put_line('El proyecto '
                           || v_proy_id
                           || ' tiene un total de '
                           || v_horas_totales || ' horas.');

   end;

   dbms_output.put_line('Este mensaje del bloque exterior no se verá si hubo excepción.');
exception
   when e_sin_tareas then
      dbms_output.put_line('El proyecto no tiene horas registradas.');
   when others then
      dbms_output.put_line('Ocurrió un error inesperado en el bloque exterior.');
end;
/