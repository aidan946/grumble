import envoy
import gleam/erlang/process
import gleam/option.{Some}
import gleam/otp/static_supervisor as supervisor
import grumble/app/router
import grumble/app/web
import mist
import pog
import wisp
import wisp/wisp_mist

pub fn main() {
  wisp.configure_logger()
  let secret_key_base = wisp.random_string(64)

  let db_connection = process.new_name("grumble_db")
  let assert Ok(_) = start_db_supervisor(db_connection)
  let db = pog.named_connection(db_connection)
  let context = web.Context(db: db)

  let handler = router.handle_request(_, context)

  let assert Ok(_) =
    handler
    |> wisp_mist.handler(secret_key_base)
    |> mist.new
    |> mist.port(8000)
    |> mist.start

  process.sleep_forever()
}

pub fn start_db_supervisor(pool_name: process.Name(pog.Message)) {
  let assert Ok(db_host) = envoy.get("DBHOST")
  let assert Ok(db_database) = envoy.get("DBDATABASE")
  let assert Ok(db_password) = envoy.get("DBPASSWORD")

  let pool_child =
    pog.default_config(pool_name)
    |> pog.host(db_host)
    |> pog.database(db_database)
    |> pog.password(Some(db_password))
    |> pog.pool_size(15)
    |> pog.supervised

  supervisor.new(supervisor.RestForOne)
  |> supervisor.add(pool_child)
  |> supervisor.start
}
