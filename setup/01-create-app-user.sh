#!/usr/bin/env bash
set -euo pipefail

APP_USER="${APP_USER:-pool_app}"
APP_USER_PASSWORD="${APP_USER_PASSWORD:-change_this_local_demo_password}"

sqlplus -L -S / as sysdba <<SQL
set define off
alter session set container = FREEPDB1;

declare
  user_count number;
begin
  select count(*)
    into user_count
    from dba_users
   where username = upper('${APP_USER}');

  if user_count = 0 then
    execute immediate 'create user ${APP_USER} identified by "${APP_USER_PASSWORD}"';
  end if;
end;
/

grant create session to ${APP_USER};
SQL
