
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:init-fn 'app.client/main!) (:reload-fn 'app.client/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/ClientOp
    :http $ {} (:init-fn 'app.wasi.http/handle-request) (:mode :native) (:reload-fn 'app.wasi.http/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :server $ {} (:init-fn 'app.server/main!) (:reload-fn 'app.server/reload!) (:target :native)
      :modules $ []
    :wasi-host $ {} (:init-fn 'app.wasi-host/main!) (:reload-fn 'app.wasi-host/reload!) (:target :native)
      :modules $ []
    :web $ {} (:init-fn 'app.wasi.web/main!) (:mode :js) (:reload-fn 'app.wasi.web/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.wasi.web-types/WebOp
  :files $ {}
    'app.browser $ %{} 'FileEntry
      :defs $ {}
        'Dayjs $ %{} 'CodeEntry
          :code $ quote $ deftrait Dayjs
            .format $ Fn app.browser/Dayjs String $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'event-value $ %{} 'CodeEntry
          :code $ quote $ defn event-value (event) (respo.core/event-value event)
          :schema $ quote $ Fn respo.schema/RespoEvent (-> String)
        'focus-input! $ %{} 'CodeEntry
          :code $ quote $ defn focus-input! ()
            match (browser/query-selector |.input)
              (:none) &unit
              (:some input) (browser/element-focus! input)
          :schema $ quote $ Fn (-> Unit)
        'format-time $ %{} 'CodeEntry
          :code $ quote $ defn format-time (time pattern)
            let
                make-date $ js-cast dayjs $ Fn Number (-> app.browser/Dayjs) (:features :js-ffi)
                date $ make-date time
              .format date pattern
          :schema $ quote $ Fn Number String (-> String) (:features :js-ffi)
        'refresh! $ %{} 'CodeEntry
          :code $ quote $ defn refresh! ()
            browser/location-replace! $ str
              .-origin $ browser/location-host
              , |?time= $ host/now-ms
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.browser $ :require (|dayjs :default dayjs) (js-ffi.browser :as browser) (js-ffi.shared :as host)
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*local-state $ %{} 'CodeEntry
          :code $ quote $ defref *local-state
            schema/LocalState :login (schema/LoginState :username | :password |) :dashboard (schema/DashboardState :pop? false :draft | :time 0) :confirming $ #{}
          :schema $ quote $ Ref schema/LocalState
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store None
          :schema $ quote $ Ref (Option schema/Store)
        '*wire-store $ %{} 'CodeEntry
          :code $ quote $ defref *wire-store None
          :schema $ quote $ Ref (Option edn-diff/TwigVal)
        'connect! $ %{} 'CodeEntry
          :code $ quote $ defn connect! () (reset! *wire-store None) (reset! *store None) (render-app!)
            let
                opened $ fn (event) (simulate-login!) &unit
                closed $ fn (event) (reset! *wire-store None) (reset! *store None) (render-app!) (host/console-error! |Lost-connection) &unit
              ws-edn.client/ws-connect-typed! (connection-url)
                ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                ws-edn.client/ClientCallbacks :on-open (Some opened) :on-close (Some closed) :on-error None :on-data $ Some on-server-data
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'connection-url $ %{} 'CodeEntry
          :code $ quote $ defn connection-url ()
            let
                location $ browser/location-host
                query $ host/search-params-create $ .-search location
                server-host $ .unwrap-or (host/search-params-get query |host) (.-hostname location)
                server-port $ .unwrap-or (host/search-params-get query |port)
                  str $ :port config/site
              str |ws:// server-host |: server-port
          :schema $ quote $ Fn (-> String) (:features :js-ffi)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (action)
            match action
              (app.schema/LocalOp state-op)
                do
                  match state-op
                    (:login state)
                      reset! *local-state $ assoc @*local-state :login state
                    (:dashboard state)
                      reset! *local-state $ assoc @*local-state :dashboard state
                    (:confirm-remove id show?)
                      let
                          confirming $ :confirming @*local-state
                        reset! *local-state $ assoc @*local-state :confirming $ if show? (.include confirming id) (.exclude confirming id)
                  render-app!
              (app.schema/Op op)
                match op
                  (:effect/connect) (connect!)
                  _ $ ws-send! $ schema/encode-op-frame op
            , &unit
          :schema $ quote $ Fn schema/ClientOp (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            render-app!
            connect!
            on-page-touch $ fn () $ match @*store
              (:none) (connect!)
              (:some store) &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            .unwrap $ dom/query-selector |.app
          :schema $ quote $ Fn (-> respo.dom/DomElement)
        'on-server-data $ %{} 'CodeEntry
          :code $ quote $ defn on-server-data (data)
            match
              try-js $ match data
                (:list items)
                  if
                    and
                      = 2 $ .len items
                      match
                        .unwrap $ .get items 0
                        (:tag s) (= s |patch)
                        _ false
                    match
                      .unwrap $ .get items 1
                      (:list raw-changes)
                        match (edn-diff/edn->twig-changes raw-changes)
                          (:err msg) (raise msg)
                          (:ok changes)
                            let
                                base $ .unwrap-or @*wire-store $ edn-diff/TwigVal :nil
                              match (edn-diff/try-patch-twig-val base changes)
                                (:ok candidate)
                                  let
                                      decoded $ schema/decode-store candidate
                                    reset! *wire-store $ Some candidate
                                    reset! *store $ Some decoded
                                    render-app!
                                (:err error)
                                  raise $ edn-diff/twig-patch-error-message error
                      _ $ raise |Unsupported-server-message
                    raise |Unsupported-server-message
                _ $ raise |Expected-server-message-list
              (:ok _) &unit
              (:err error)
                let
                    show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
                  host/console-error! $ str |Rejected-server-patch: error
                  show-hud! |error $ str error
            , &unit
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                or (js-present? client-errors) (js-present? server-errors)
                show-hud! |error $ str client-errors &newline server-errors
                do
                  show-hud! |inactive $ assert-type nil $ JsNullish String
                  clear-cache!
                  render-app!
                  println |Code-updated
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            render-with! (mount-target)
              fn () $ comp-container @*local-state @*store
              , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'simulate-login! $ %{} 'CodeEntry
          :code $ quote $ defn simulate-login! ()
            match
              browser/storage-get $ :storage-key config/site
              (:none) &unit
              (:some content)
                match
                  try-js $ match (edn:parse content)
                    (:ok parsed)
                      ws-send! $ schema/encode-op-frame $ schema/Op :user/log-in (schema/decode-credentials parsed)
                    (:err msg) (raise msg)
                  (:ok _) &unit
                  (:err error)
                    host/console-error! $ str |Invalid-saved-login: error
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.client $ :require
          respo.core :refer $ render-with! clear-cache!
          respo.ffi.browser :as dom
          app.comp.container :refer $ comp-container
          app.schema :as schema
          app.config :as config
          ws-edn.client :refer $ ws-connect! ws-send!
          recollect.edn-diff :as edn-diff
          cumulo-util.core :refer $ on-page-touch
          js-ffi.browser :as browser
          js-ffi.shared :as host
          |bottom-tip :default hud!
          |./calcit.build-errors :default client-errors
          |../js-out/calcit.build-errors :default server-errors
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-container (local-state maybe-store)
            match maybe-store
              (:none)
                assert-type (comp-offline) 'respo.schema/ChildNode
              (:some store)
                let
                    body $ match (:user store)
                      (:none)
                        assert-type
                          comp-login $ :login local-state
                          , 'respo.schema/ChildNode
                      (:some user)
                        match (:router store)
                          (:none)
                            assert-type (<> |Missing-route) 'respo.schema/ChildNode
                          (:some router)
                            match (:name router)
                              :home $ assert-type
                                comp-dashboard (:dashboard local-state) (:confirming local-state) (:timedrops router)
                                , 'respo.schema/ChildNode
                              :profile $ assert-type
                                comp-profile user $ :members router
                                , 'respo.schema/ChildNode
                              _ $ assert-type
                                <> $ str router
                                , 'respo.schema/ChildNode
                  assert-type
                    div
                      {} $ :style $ merge ui/global ui/fullscreen ui/column
                      comp-navigation (:logged-in? store) (:count store)
                      , body
                        comp-status-color $ :color store
                        if dev?
                          Some $ comp-inspect |Store store $ {} (:bottom 0) (:left 0) (:max-width |100%)
                          , None
                        comp-messages
                          filter-map-kv
                            :messages $ :session store
                            fn (id message)
                              MapEntryDecision :keep id $ {}
                                :id $ :id message
                                :text $ :text message
                          {}
                          fn (info d!)
                            d! $ app.schema/Op :session/remove-message $ decode-map-as
                              .unwrap $ get info :id
                              , 'String
                        if dev?
                          Some $ comp-dev-reel $ :reel-length store
                          , None
                    , 'respo.schema/ChildNode
          :schema $ quote $ Fn schema/LocalState (Option schema/Store) (-> respo.schema/Component)
        'comp-dev-reel $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-dev-reel (size)
            div
              {} $ :class-name css-reel
              <> $ str "|Length: " size
              space-x 8
              span $ {} (:inner-text |Reset) (:class-name css-click)
                :on-click $ fn (_event d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/ClientOp $ -> Unit
                    -> Unit
                  d! $ app.schema/Op :reel/reset
              space-x 8
              span $ {} (:inner-text |Merge) (:class-name css-click)
                :on-click $ fn (_event d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/ClientOp $ -> Unit
                    -> Unit
                  d! $ app.schema/Op :reel/merge
              space-x 8
              span $ {} (:inner-text |Persist) (:class-name css-click)
                :on-click $ fn (_event d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/ClientOp $ -> Unit
                    -> Unit
                  d! $ app.schema/Op :effect/persist
          :schema $ quote $ Fn Number (-> respo.schema/Component)
        'comp-offline $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-offline ()
            div
              {} $ :style $ merge ui/global ui/fullscreen ui/column-dispersive
                {} $ :background-color $ :theme config/site
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url(" (:icon config/site) "|)"
                  :width 128
                  :height 128
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/ClientOp $ -> Unit
                      -> Unit
                    d! $ app.schema/Op :effect/connect
                <> "|No connection..." $ {} (:font-family ui/font-fancy) (:font-size 24)
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} $ :style
              let
                  size 24
                {} (:width size) (:height size) (:position :absolute) (:bottom 60) (:left 8) (:background-color color) (:border-radius |50%) (:opacity 0.6) (:pointer-events :none)
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'style-body $ %{} 'CodeEntry
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :schema $ quote $ Map Tag String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require
          hsl.core :refer $ hsl
          respo-ui.core :as ui
          respo.core :refer $ defcomp <> div span action-> cursor-> button
          respo.comp.inspect :refer $ comp-inspect
          respo.comp.space :refer $ space-x
          app.comp.navigation :refer $ comp-navigation
          app.comp.profile :refer $ comp-profile
          app.comp.login :refer $ comp-login
          respo-message.comp.messages :refer $ comp-messages
          cumulo-reel.comp.reel :refer $ css-reel css-click
          app.config :refer $ dev?
          app.schema :as schema
          app.config :as config
          app.comp.dashboard :refer $ comp-dashboard
    'app.comp.dashboard $ %{} 'FileEntry
      :defs $ {} $ 'comp-dashboard
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-dashboard (state confirming timedrops)
            div
              {} $ :style $ {} (:padding 16)
              div ({})
                button $ {} (:style ui/button) (:inner-text |Drop)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/ClientOp $ -> Unit
                      -> Unit
                    d! $ app.schema/LocalOp :dashboard $ schema/DashboardState :pop? true :draft | :time (host/now-ms)
                    browser/set-timeout!
                      fn () $ adapter/focus-input!
                      , 200
                    , &unit
              space-y 16
              keyed-> ({})
                ->
                  map-list-kv timedrops $ fn (id item) item
                  sort $ fn (a b)
                    - (:time b) (:time a)
                  map $ fn (timedrop)
                    keyed-component (:id timedrop)
                      comp-timedrop
                        .includes? confirming $ :id timedrop
                        , timedrop
              comp-modal
                {} (:title |Demo)
                  :style $ {} $ :width 400
                  :container-style $ {}
                  :render $ fn (on-close)
                    fn-type $ Fn
                      Fn
                        Fn schema/ClientOp $ -> Unit
                        -> Unit
                      -> respo.schema/Element
                    div
                      {} $ :style $ {} (:min-width 260)
                      <>
                        adapter/format-time (:time state) "|MM-DD HH:mm:ss"
                        {} (:font-size 24) (:font-family ui/font-fancy)
                      div ({})
                        input $ {} (:class-name |input)
                          :style $ merge ui/input $ {} (:width |100%)
                          :value $ :draft state
                          :placeholder "|Some notes"
                          :on-input $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/ClientOp $ -> Unit
                              -> Unit
                            d! $ app.schema/LocalOp :dashboard $ assoc state :draft (adapter/event-value e)
                      space-y 8
                      div
                        {} $ :style ui/row-parted
                        span $ {}
                        button $ {} (:style ui/button) (:inner-text |Submit)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/ClientOp $ -> Unit
                              -> Unit
                            on-close d!
                            d! $ app.schema/Op :timedrop/create-one $ app.schema/TimedropInput :time (:time state) :text (:draft state)
                :pop? state
                fn (d!)
                  fn-type $ Fn
                    Fn schema/ClientOp (-> Unit) (:features :io :state)
                    -> Unit
                    :features :io :state
                  d! $ app.schema/LocalOp :dashboard $ assoc state :pop? false
          :schema $ quote $ Fn schema/DashboardState (Set String) (Map String schema/Timedrop) (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.dashboard $ :require
          hsl.core :refer $ hsl
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp keyed-> keyed-component <> span div button input
          respo.comp.space :refer $ space-y
          app.config :as config
          app.comp.kit :refer $ comp-title
          app.comp.timedrop :refer $ comp-timedrop
          respo-alerts.core :refer $ comp-modal
          js-ffi.browser :as browser
          js-ffi.shared :as host
          app.browser :as adapter
    'app.comp.kit $ %{} 'FileEntry
      :defs $ {} $ 'comp-title
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-title (title)
            <> title $ {} (:font-family ui/font-fancy) (:font-size 20)
          :schema $ quote $ Fn String (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.kit $ :require
          hsl.core :refer $ hsl
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div button
          respo.comp.space :refer $ =<
          app.config :as config
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-login (state)
            div
              {} $ :style $ {} (:display :flex) (:align-items :center) (:justify-content :center)
              div ({})
                div
                  {} $ :style $ {}
                  div ({})
                    input $ {} (:placeholder |Username)
                      :value $ :username state
                      :style ui/input
                      :on-input $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn app.schema/ClientOp $ -> Unit
                          -> Unit
                        d! $ app.schema/LocalOp :login $ assoc state :username (adapter/event-value e)
                  space-y 8
                  div ({})
                    input $ {} (:placeholder |Password)
                      :value $ :password state
                      :style ui/input
                      :on-input $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn app.schema/ClientOp $ -> Unit
                          -> Unit
                        d! $ app.schema/LocalOp :login $ assoc state :password (adapter/event-value e)
                space-y 8
                div
                  {} $ :style $ {} (:text-align :right)
                  span $ {} (:inner-text "|Sign up")
                    :style $ merge ui/link
                    :on-click $ on-submit (:username state) (:password state) true
                  space-x 8
                  span $ {} (:inner-text "|Log in")
                    :style $ merge ui/link
                    :on-click $ on-submit (:username state) (:password state) false
          :schema $ quote $ Fn app.schema/LoginState (-> respo.schema/Component)
        'on-submit $ %{} 'CodeEntry
          :code $ quote $ defn on-submit (username password signup?)
            fn (event dispatch!)
              dispatch! $ let
                  credentials $ assert-type ([] username password) (Tuple String String)
                if signup? (app.schema/Op :user/sign-up credentials) (app.schema/Op :user/log-in credentials)
              browser/storage-set! (:storage-key config/site)
                format-cirru-edn $ [] username password
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn app.schema/ClientOp $ -> Unit
              -> Unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.login $ :require
          respo.core :refer $ defcomp <> div input button span
          respo.comp.space :refer $ space-x space-y
          respo.comp.inspect :refer $ comp-inspect
          respo-ui.core :as ui
          app.style :as style
          app.config :as config
          js-ffi.browser :as browser
          js-ffi.shared :as host
          app.browser :as adapter
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {} $ 'comp-navigation
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-navigation (logged-in? count-members)
            div
              {} $ :style $ merge ui/row-center
                {} (:height 48) (:justify-content :space-between) (:padding "|0 16px") (:font-size 16)
                  :border-bottom $ str "|1px solid " $ hsl 0 0 0
                  :font-family ui/font-fancy
                  :background-color $ :theme config/site
              div
                {}
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/ClientOp $ -> Unit
                      -> Unit
                    d! $ app.schema/Op :router/change $ assoc app.schema/router :name :home
                  :style $ {} $ :cursor :pointer
                <> $ :title config/site
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/ClientOp $ -> Unit
                      -> Unit
                    d! $ app.schema/Op :router/change $ assoc app.schema/router :name :profile
                <> $ if logged-in? |Me |Guest
                space-x 8
                <> $ str count-members
          :schema $ quote $ Fn Bool Number (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.navigation $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ space-x
          respo.core :refer $ defcomp <> action-> span div
          app.config :as config
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {} $ 'comp-profile
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} $ :style $ merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ :name user
              space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                space-x 8
                list->
                  {} $ :style ui/row
                  map-list-kv members $ fn (id username)
                    [] id $ div
                      {} $ :style $ {} (:padding "|0 8px")
                        :border $ str "|1px solid " $ hsl 0 0 80
                        :border-radius |16px
                        :margin "|0 4px"
                      <> $ .unwrap-or username |
              space-y 48
              div ({})
                button
                  {}
                    :style $ merge ui/button
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/ClientOp $ -> Unit
                        -> Unit
                      adapter/refresh!
                  <> |Refresh
                space-x 8
                button
                  {}
                    :style $ merge ui/button $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/ClientOp $ -> Unit
                        -> Unit
                      dispatch! $ app.schema/Op :user/log-out
                      browser/storage-remove! $ :storage-key config/site
                  <> "|Log out"
          :schema $ quote $ Fn schema/UserView
            Map Number $ Option String
            -> respo.schema/Component
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.profile $ :require
          respo-ui.core :refer $ hsl
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div button
          respo.comp.space :refer $ space-x space-y
          app.config :as config
          js-ffi.browser :as browser
          js-ffi.shared :as host
          app.browser :as adapter
    'app.comp.timedrop $ %{} 'FileEntry
      :defs $ {} $ 'comp-timedrop
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-timedrop (show? timedrop)
            div
              {} $ :style $ merge ui/row-parted
                {}
                  :border-bottom $ str "|1px solid " $ hsl 0 0 94
                  :padding "|8px 0"
              span ({})
                <>
                  adapter/format-time (:time timedrop) "|MM:DD HH:mm:ss"
                  {} (:font-size 20) (:font-family ui/font-fancy)
                space-x 8
                <> (:text timedrop)
                  {} (:font-size 12)
                    :color $ hsl 0 0 70
              span
                {}
                  :style $ {}
                    :color $ hsl 0 0 80
                    :cursor :pointer
                  :on-click $ fn (_event d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/ClientOp $ -> Unit
                      -> Unit
                    d! $ app.schema/LocalOp :confirm-remove (:id timedrop) true
                comp-i :x 16 $ hsl 200 80 70
              comp-confirm-modal
                {} $ :text "|Sure to delete?"
                , show?
                  fn (_info d!)
                    fn-type $ Fn (Map Tag respo-alerts.schema/EventDataValue)
                      Fn app.schema/ClientOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/Op :timedrop/remove-one $ :id timedrop
                  fn (d!)
                    fn-type $ Fn
                      Fn app.schema/ClientOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/LocalOp :confirm-remove (:id timedrop) false
          :schema $ quote $ Fn Bool app.schema/Timedrop (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.timedrop $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.core :refer $ defcomp <> span div
          respo.comp.space :refer $ space-x
          app.config :as config
          app.comp.kit :refer $ comp-title
          feather.core :refer $ comp-i
          respo-alerts.core :refer $ comp-confirm-modal
          js-ffi.browser :as browser
          js-ffi.shared :as host
          app.browser :as adapter
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            schema/Site :storage-key |timestops :storage-file |timedrops.cirru :port 11015 :title |Timedrops :icon |http://cdn.tiye.me/logo/timedrops.png :server-folder |tiye.me:servers/timedrops :theme |#eeeeff
          :schema $ quote schema/Site
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config $ :require (app.schema :as schema)
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClientOp $ %{} 'CodeEntry
          :code $ quote $ defunion ClientOp Op LocalOp
          :schema $ quote UnionDef
        'DashboardState $ %{} 'CodeEntry
          :code $ quote $ defstruct DashboardState (:pop? Bool) (:draft String) (:time Number)
          :schema $ quote StructDef
        'Db $ %{} 'CodeEntry
          :code $ quote $ defstruct Db
            :sessions $ Map Number app.schema/Session
            :users $ Map String app.schema/User
            :timedrops $ Map String app.schema/Timedrop
          :schema $ quote StructDef
        'LocalOp $ %{} 'CodeEntry
          :code $ quote $ defenum LocalOp (:login app.schema/LoginState) (:dashboard app.schema/DashboardState) (:confirm-remove String Bool)
          :schema $ quote EnumDef
        'LocalState $ %{} 'CodeEntry
          :code $ quote $ defstruct LocalState (:login app.schema/LoginState) (:dashboard app.schema/DashboardState)
            :confirming $ Set String
          :schema $ quote StructDef
        'LoginState $ %{} 'CodeEntry
          :code $ quote $ defstruct LoginState (:username String) (:password String)
          :schema $ quote StructDef
        'Message $ %{} 'CodeEntry
          :code $ quote $ defstruct Message (:id String) (:text String)
          :schema $ quote StructDef
        'Op $ %{} 'CodeEntry
          :code $ quote $ defenum Op (:session/connect) (:session/disconnect) (:session/remove-message String)
            :user/log-in $ Tuple String String
            :user/sign-up $ Tuple String String
            :user/log-out
            :router/change app.schema/Router
            :timedrop/create-one app.schema/TimedropInput
            :timedrop/remove-one String
            :states (List EdnValue) EdnValue
            :effect/connect
            :reel/reset
            :reel/merge
            :effect/persist
          :schema $ quote EnumDef
        'Router $ %{} 'CodeEntry
          :code $ quote $ defstruct Router (:name Tag)
            :title $ Option String
            :data EdnValue
            :router EdnValue
          :schema $ quote StructDef
        'RouterView $ %{} 'CodeEntry
          :code $ quote $ defstruct RouterView (:name Tag)
            :timedrops $ Map String app.schema/Timedrop
            :members $ Map Number $ Option String
          :schema $ quote StructDef
        'RouterWireValue $ %{} 'CodeEntry
          :code $ quote $ defunion RouterWireValue Tag String
          :schema $ quote UnionDef
        'Session $ %{} 'CodeEntry
          :code $ quote $ defstruct Session (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router app.schema/Router
            :messages $ Map String app.schema/Message
          :schema $ quote StructDef
        'Site $ %{} 'CodeEntry
          :code $ quote $ defstruct Site (:storage-key String) (:storage-file String) (:port Number) (:title String) (:icon String) (:server-folder String) (:theme String)
          :schema $ quote StructDef
        'Store $ %{} 'CodeEntry
          :code $ quote $ defstruct Store (:logged-in? Bool) (:session app.schema/Session) (:reel-length Number)
            :user $ Option app.schema/UserView
            :router $ Option app.schema/RouterView
            :count Number
            :color String
          :schema $ quote StructDef
        'Timedrop $ %{} 'CodeEntry
          :code $ quote $ defstruct Timedrop (:id String) (:time Number) (:text String)
          :schema $ quote StructDef
        'TimedropInput $ %{} 'CodeEntry
          :code $ quote $ defstruct TimedropInput (:time Number) (:text String)
          :schema $ quote StructDef
        'TimedropWireValue $ %{} 'CodeEntry
          :code $ quote $ defunion TimedropWireValue Number String
          :schema $ quote UnionDef
        'User $ %{} 'CodeEntry
          :code $ quote $ defstruct User (:id String) (:name String)
            :nickname $ Option String
            :avatar $ Option String
            :password String
          :schema $ quote StructDef
        'UserView $ %{} 'CodeEntry
          :code $ quote $ defstruct UserView (:id String) (:name String)
            :nickname $ Option String
            :avatar $ Option String
          :schema $ quote StructDef
        'WireFrameItem $ %{} 'CodeEntry
          :code $ quote $ defunion WireFrameItem Tag String (List app.schema/WireListElem) (Map Tag app.schema/WireMapField) EdnValue
          :schema $ quote UnionDef
        'WireListElem $ %{} 'CodeEntry
          :code $ quote $ defunion WireListElem String EdnValue
          :schema $ quote UnionDef
        'WireMapField $ %{} 'CodeEntry
          :code $ quote $ defunion WireMapField Number Tag String
          :schema $ quote UnionDef
        'WireOp $ %{} 'CodeEntry
          :code $ quote $ defenum WireOp (:session/connect) (:session/disconnect)
            :session/remove-message $ Map Tag String
            :user/log-in $ Tuple String String
            :user/sign-up $ Tuple String String
            :user/log-out
            :router/change $ Map Tag RouterWireValue
            :timedrop/create-one $ Map Tag TimedropWireValue
            :timedrop/remove-one String
            :states (List EdnValue) EdnValue
            :effect/connect
            :reel/reset
            :reel/merge
            :effect/persist
          :schema $ quote EnumDef
        'database $ %{} 'CodeEntry
          :code $ quote $ def database
            Db :sessions ({}) :users ({}) :timedrops $ {}
          :schema $ quote Db
        'decode-credentials $ %{} 'CodeEntry
          :code $ quote $ defn decode-credentials (raw)
            match raw
              (:list items)
                if
                  = 2 $ .len items
                  let
                      u $ edn->string $ .unwrap (.get items 0)
                      p $ edn->string $ .unwrap (.get items 1)
                    assert-type ([] u p) (Tuple String String)
                  raise "|Expected 2-element credentials list"
              _ $ raise "|Expected credentials list"
          :schema $ quote $ Fn EdnValue
            -> $ Tuple String String
        'decode-database $ %{} 'CodeEntry
          :code $ quote $ defn decode-database (raw)
            match (try-decode-database raw)
              (:ok v) v
              (:err msg) (raise msg)
          :schema $ quote $ Fn EdnValue (-> Db)
          :tests $ []
            %{} 'TestEntry (:name |legacy-flat-map-and-nil-option)
              :code $ quote $ let
                  text "|{} (:users ({} (|u ({} (:id |u) (:name |Ada) (:password |hash) (:nickname nil) (:avatar nil))))) (:sessions ({})) (:timedrops ({} (|t ({} (:id |t) (:time 1000) (:text |first)))))"
                  raw $ match (edn:parse text)
                    (:ok v) v
                    (:err msg) (raise msg)
                  db $ decode-database raw
                  user $ .unwrap $ get (:users db) |u
                  timedrop-value $ .unwrap $ get (:timedrops db) |t
                assert= None $ :avatar user
                assert= None $ :nickname user
                assert= |Ada $ :name user
                assert= 1000 $ :time timedrop-value
                assert= |first $ :text timedrop-value
              :tags $ #{} :migration :unit
            %{} 'TestEntry (:name |reject-malformed-domain-data)
              :code $ quote $ let
                  text $ format-cirru-edn $ {}
                    :timedrops $ {} $ |t
                      {} (:id |t) (:time |bad) (:text |first)
                  raw $ match (edn:parse text)
                    (:ok v) v
                    (:err msg) (raise msg)
                assert= true $ .err? $ try-decode-database raw
              :tags $ #{} :migration :unit
        'decode-message $ %{} 'CodeEntry
          :code $ quote $ defn decode-message (raw)
            let
                m $ edn-map raw
              Message :id
                edn->string $ edn-req m |id
                , :text $ edn->string $ edn-req m |text
          :schema $ quote $ Fn EdnValue (-> Message)
        'decode-op $ %{} 'CodeEntry
          :code $ quote $ defn decode-op (raw)
            match (try-decode-op raw)
              (:ok v) v
              (:err msg) (raise msg)
          :schema $ quote $ Fn EdnValue (-> Op)
          :tests $ []
            %{} 'TestEntry (:name |checked-operation-wire-roundtrip)
              :code $ quote $ let
                  original $ WireOp :timedrop/create-one $ {} (:time 1000) (:text |first)
                  typed $ parse-op-text "|:: :timedrop/create-one $ {} (:time 1000) (:text |first)"
                assert= original $ encode-op typed
                assert=
                  Op :user/log-in $ assert-type ([] |Ada |secret) (Tuple String String)
                  parse-op-text "|:: :user/log-in $ [] |Ada |secret"
                assert= true $ .err? $ try-parse-op-text "|:: :user/log-in $ [] |Ada"
                assert= (WireOp :reel/reset)
                  encode-op $ parse-op-text "|:: :reel/reset"
                assert= (WireOp :reel/merge)
                  encode-op $ parse-op-text "|:: :reel/merge"
                assert= (WireOp :effect/persist)
                  encode-op $ parse-op-text "|:: :effect/persist"
              :tags $ #{} :migration :unit
            %{} 'TestEntry (:name |legacy-message-removal)
              :code $ quote $ let
                  operation $ Op :session/remove-message |msg
                  legacy "|:: :session/remove-message $ {} (:id |msg) (:index 2) (:time 1000) (:token |legacy)"
                assert= operation $ parse-op-text "|:: :session/remove-message |msg"
                assert= operation $ parse-op-text legacy
                assert=
                  WireOp :session/remove-message $ {} $ :id |msg
                  encode-op operation
                assert= true $ .err? $ try-parse-op-text "|:: :session/remove-message $ {} (:id 2)"
                assert= true $ .err? $ try-parse-op-text "|:: :session/remove-message $ {} (:id |msg) (|extension 2)"
              :tags $ #{} :migration :unit
        'decode-optional-string $ %{} 'CodeEntry
          :code $ quote $ defn decode-optional-string (raw)
            match raw
              (:nil) None
              (:string s) (Some s)
              _ $ raise |Invalid-optional-string
          :schema $ quote $ Fn EdnValue
            -> $ Option String
        'decode-router $ %{} 'CodeEntry
          :code $ quote $ defn decode-router (raw)
            let
                m $ edn-map raw
                name $ match (edn-get m |name)
                  (:some v) (edn->tag v)
                  (:none) :home
                title $ .and-then (edn-get m |title) decode-optional-string
                data $ .unwrap-or (edn-get m |data) (EdnValue :nil)
                sub-router $ .unwrap-or (edn-get m |router) (EdnValue :nil)
              Router :name name :title title :data data :router sub-router
          :schema $ quote $ Fn EdnValue (-> Router)
        'decode-store $ %{} 'CodeEntry
          :code $ quote $ defn decode-store (twig)
            let
                m $ edn-map $ edn-diff/twig-val->edn twig
                logged-in? $ edn->bool $ edn-req m |logged-in?
                sess $ normalize-session $ edn-req m |session
                reel-length $ edn->number $ edn-req m |reel-length
                user $ normalize-optional-user $ edn-req m |user
                r $ normalize-optional-router-view $ edn-req m |router
                cnt $ edn->number $ edn-req m |count
                color $ edn->string $ edn-req m |color
              Store :logged-in? logged-in? :session sess :reel-length reel-length :user user :router r :count cnt :color color
          :schema $ quote $ Fn edn-diff/TwigVal (-> Store)
          :tests $ [] $ %{} 'TestEntry (:name |serialized-nominal-diff-patch-recovers-store)
            :code $ quote $ let
                guest $ assoc session :id 7
                before $ Store :logged-in? false :session guest :reel-length 0 :user None :router None :count 0 :color |#fff
                signed-in $ -> guest
                  assoc :user-id $ Some |u
                  assoc :router $ assoc router :name :profile
                view $ UserView :id |u :name |Ada :nickname None :avatar None
                route $ RouterView :name :profile :timedrops ({}) :members $ {}
                  7 $ Some |Ada
                  8 None
                after $ Store :logged-in? true :session signed-in :reel-length 0 :user (Some view) :router (Some route) :count 2 :color |#fff
                twig-before $ store->twig-val before
                twig-after $ store->twig-val after
                frame $ .unwrap $ edn-diff/diff-client-twig (Some twig-before) twig-after
                wire-changes $ match (edn-diff/parse-patch-frame frame)
                  (:ok cs) cs
                  (:err msg) (raise msg)
                recovered $ match (edn-diff/try-patch-twig-val twig-before wire-changes)
                  (:ok value) (decode-store value)
                  (:err error)
                    raise $ edn-diff/twig-patch-error-message error
                initial $ decode-store twig-before
              assert= before initial
              assert= after recovered
            :tags $ #{} :migration :unit
        'decode-timedrop $ %{} 'CodeEntry
          :code $ quote $ defn decode-timedrop (raw)
            let
                m $ edn-map raw
              Timedrop :id
                edn->string $ edn-req m |id
                , :time
                  edn->number $ edn-req m |time
                  , :text $ edn->string $ edn-req m |text
          :schema $ quote $ Fn EdnValue (-> Timedrop)
        'decode-timedrop-map $ %{} 'CodeEntry
          :code $ quote $ defn decode-timedrop-map (raw)
            let
                init $ assert-type ({}) (Map String Timedrop)
              foldl
                map-entries $ edn-map raw
                , init $ fn (acc entry)
                  assoc acc
                    edn->string $ :key entry
                    decode-timedrop $ :value entry
          :schema $ quote $ Fn EdnValue
            -> $ Map String Timedrop
        'decode-user $ %{} 'CodeEntry
          :code $ quote $ defn decode-user (raw)
            let
                m $ edn-map raw
                id $ edn->string $ edn-req m |id
                name $ edn->string $ edn-req m |name
                password $ edn->string $ edn-req m |password
                nickname $ .and-then (edn-get m |nickname) decode-optional-string
                avatar $ .and-then (edn-get m |avatar) decode-optional-string
              User :id id :name name :password password :nickname nickname :avatar avatar
          :schema $ quote $ Fn EdnValue (-> User)
        'decode-user-view $ %{} 'CodeEntry
          :code $ quote $ defn decode-user-view (raw)
            let
                m $ edn-map raw
                id $ edn->string $ edn-req m |id
                name $ edn->string $ edn-req m |name
                nickname $ .and-then (edn-get m |nickname) decode-optional-string
                avatar $ .and-then (edn-get m |avatar) decode-optional-string
              UserView :id id :name name :nickname nickname :avatar avatar
          :schema $ quote $ Fn EdnValue (-> UserView)
        'edn->bool $ %{} 'CodeEntry
          :code $ quote $ defn edn->bool (v)
            match v
              (:bool b) b
              _ $ raise "|Expected bool"
          :schema $ quote $ Fn EdnValue (-> Bool)
        'edn->number $ %{} 'CodeEntry
          :code $ quote $ defn edn->number (v)
            match v
              (:number n) n
              _ $ raise "|Expected number"
          :schema $ quote $ Fn EdnValue (-> Number)
        'edn->string $ %{} 'CodeEntry
          :code $ quote $ defn edn->string (v)
            match v
              (:string s) s
              _ $ raise "|Expected string"
          :schema $ quote $ Fn EdnValue (-> String)
        'edn->tag $ %{} 'CodeEntry
          :code $ quote $ defn edn->tag (v)
            match v
              (:tag s) (to-tag s)
              _ $ raise "|Expected tag"
          :schema $ quote $ Fn EdnValue (-> Tag)
        'edn->twig-or-nil $ %{} 'CodeEntry
          :code $ quote $ defn edn->twig-or-nil (v)
            match (edn-diff/edn->twig-val v)
              (:ok tv) tv
              (:err _) (edn-diff/TwigVal :nil)
          :schema $ quote $ Fn EdnValue (-> edn-diff/TwigVal)
        'edn-get $ %{} 'CodeEntry
          :code $ quote $ defn edn-get (m key)
            get m $ EdnValue :tag key
          :schema $ quote $ Fn (Map EdnValue EdnValue) String
            -> $ Option EdnValue
        'edn-map $ %{} 'CodeEntry
          :code $ quote $ defn edn-map (raw)
            match raw
              (:map m) m
              _ $ raise "|Expected EdnValue map"
          :schema $ quote $ Fn EdnValue
            -> $ Map EdnValue EdnValue
        'edn-req $ %{} 'CodeEntry
          :code $ quote $ defn edn-req (m key)
            match
              get m $ EdnValue :tag key
              (:some v) v
              (:none)
                raise $ str "|Missing field: :" key
          :schema $ quote $ Fn (Map EdnValue EdnValue) String (-> EdnValue)
        'encode-op $ %{} 'CodeEntry
          :doc "|Legacy WebSocket encoding intentionally produces anonymous Cirru EDN enum values."
          :code $ quote $ defn encode-op (op)
            match op
              (:session/connect) (WireOp :session/connect)
              (:session/disconnect) (WireOp :session/disconnect)
              (:session/remove-message id)
                WireOp :session/remove-message $ {} $ :id id
              (:user/log-in credentials) (WireOp :user/log-in credentials)
              (:user/sign-up credentials) (WireOp :user/sign-up credentials)
              (:user/log-out) (WireOp :user/log-out)
              (:router/change route)
                let
                    empty-route $ assert-type ({}) (Map Tag RouterWireValue)
                    base $ assoc empty-route :name $ :name route
                  .fold (:title route)
                    fn () $ WireOp :router/change base
                    fn (title)
                      WireOp :router/change $ assoc base :title title
              (:timedrop/create-one input)
                let
                    empty-td $ assert-type ({}) (Map Tag TimedropWireValue)
                  WireOp :timedrop/create-one $ -> empty-td
                    assoc :time $ :time input
                    assoc :text $ :text input
              (:timedrop/remove-one id) (WireOp :timedrop/remove-one id)
              (:states cursor state) (WireOp :states cursor state)
              (:effect/connect) (WireOp :effect/connect)
              (:reel/reset) (WireOp :reel/reset)
              (:reel/merge) (WireOp :reel/merge)
              (:effect/persist) (WireOp :effect/persist)
          :schema $ quote $ Fn Op (-> WireOp)
        'encode-op-frame $ %{} 'CodeEntry
          :code $ quote $ defn encode-op-frame (op)
            let
                empty-wire $ assert-type ([]) (List WireFrameItem)
              match op
                (:session/connect) (conj empty-wire :session/connect)
                (:session/disconnect) (conj empty-wire :session/disconnect)
                (:session/remove-message id)
                  let
                      empty-map $ assert-type ({}) (Map Tag WireMapField)
                    -> empty-wire (conj :session/remove-message)
                      conj $ assoc empty-map :id id
                (:user/log-in credentials)
                  let[] (username password) credentials $ let
                      pair $ assert-type ([] username password) (List WireListElem)
                    -> empty-wire (conj :user/log-in) (conj pair)
                (:user/sign-up credentials)
                  let[] (username password) credentials $ let
                      pair $ assert-type ([] username password) (List WireListElem)
                    -> empty-wire (conj :user/sign-up) (conj pair)
                (:user/log-out) (conj empty-wire :user/log-out)
                (:router/change route)
                  let
                      empty-route $ assert-type ({}) (Map Tag WireMapField)
                      base $ assoc empty-route :name $ :name route
                      payload $ .fold (:title route)
                        fn () base
                        fn (title) (assoc base :title title)
                    -> empty-wire (conj :router/change) (conj payload)
                (:timedrop/create-one input)
                  let
                      empty-td $ assert-type ({}) (Map Tag WireMapField)
                      payload $ -> empty-td
                        assoc :time $ :time input
                        assoc :text $ :text input
                    -> empty-wire (conj :timedrop/create-one) (conj payload)
                (:timedrop/remove-one id)
                  -> empty-wire (conj :timedrop/remove-one) (conj id)
                (:states cursor state)
                  let
                      cursor-items $ map cursor $ fn (item) (assert-type item WireListElem)
                    -> empty-wire (conj :states) (conj cursor-items) (conj state)
                (:effect/connect) (conj empty-wire :effect/connect)
                (:reel/reset) (conj empty-wire :reel/reset)
                (:reel/merge) (conj empty-wire :reel/merge)
                (:effect/persist) (conj empty-wire :effect/persist)
          :schema $ quote $ Fn Op
            -> $ List WireFrameItem
        'normalize-optional-router-view $ %{} 'CodeEntry
          :code $ quote $ defn normalize-optional-router-view (raw)
            match raw
              (:nil) None
              _ $ Some $ normalize-router-view raw
          :schema $ quote $ Fn EdnValue
            -> $ Option RouterView
        'normalize-optional-user $ %{} 'CodeEntry
          :code $ quote $ defn normalize-optional-user (raw)
            match raw
              (:nil) None
              _ $ Some $ decode-user-view raw
          :schema $ quote $ Fn EdnValue
            -> $ Option UserView
        'normalize-router-view $ %{} 'CodeEntry
          :code $ quote $ defn normalize-router-view (raw)
            let
                m $ edn-map raw
                timedrops $ decode-timedrop-map $ edn-req m |timedrops
                init-members $ assert-type ({})
                  Map Number $ Option String
                members $ foldl
                  map-entries $ edn-map $ edn-req m |members
                  , init-members $ fn (acc entry)
                    assoc acc
                      edn->number $ :key entry
                      decode-optional-string $ :value entry
              RouterView :name
                edn->tag $ edn-req m |name
                , :timedrops timedrops :members members
          :schema $ quote $ Fn EdnValue (-> RouterView)
        'normalize-session $ %{} 'CodeEntry
          :code $ quote $ defn normalize-session (raw)
            let
                m $ edn-map raw
                id $ edn->number $ edn-req m |id
                user-id $ .and-then (edn-get m |user-id) decode-optional-string
                nickname $ .and-then (edn-get m |nickname) decode-optional-string
                route $ match (edn-get m |router)
                  (:some r) (decode-router r)
                  (:none) router
                init-msgs $ assert-type ({}) (Map String Message)
                messages $ match (edn-get m |messages)
                  (:none) init-msgs
                  (:some msgs-edn)
                    foldl
                      map-entries $ edn-map msgs-edn
                      , init-msgs $ fn (acc entry)
                        assoc acc
                          edn->string $ :key entry
                          decode-message $ :value entry
              Session :id id :user-id user-id :nickname nickname :router route :messages messages
          :schema $ quote $ Fn EdnValue (-> Session)
        'normalize-wire-op-text $ %{} 'CodeEntry
          :code $ quote $ defn normalize-wire-op-text (raw) (wss-wire/normalize-wire-op-text raw)
          :schema $ quote $ Fn String
            -> $ Result String String
        'parse-op-text $ %{} 'CodeEntry
          :code $ quote $ defn parse-op-text (raw)
            match (try-parse-op-text raw)
              (:ok v) v
              (:err msg) (raise msg)
          :schema $ quote $ Fn String (-> Op)
        'router $ %{} 'CodeEntry
          :code $ quote $ def router
            Router :name :home :title None :data (EdnValue :nil) :router $ EdnValue :nil
          :schema $ quote Router
        'router->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn router->twig-val (r)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ to-string (:name r)
              edn-diff/twig-entry-tag |title $ edn-diff/twig-opt-str $ :title r
              edn-diff/twig-entry-tag |data $ edn->twig-or-nil $ :data r
              edn-diff/twig-entry-tag |router $ edn->twig-or-nil $ :router r
          :schema $ quote $ Fn Router (-> edn-diff/TwigVal)
        'router-view->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn router-view->twig-val (rv)
            let
                td-entries $ map
                  map-entries $ :timedrops rv
                  fn (entry)
                    let
                        k $ edn-diff/TwigKey :string $ :key entry
                        v $ timedrop->twig-val $ :value entry
                      edn-diff/TwigEntry :key k :val v
                member-entries $ map
                  map-entries $ :members rv
                  fn (entry)
                    let
                        k $ edn-diff/TwigKey :number $ :key entry
                        v $ edn-diff/twig-opt-str $ :value entry
                      edn-diff/TwigEntry :key k :val v
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ to-string (:name rv)
                edn-diff/twig-entry-tag |timedrops $ edn-diff/TwigVal :map td-entries
                edn-diff/twig-entry-tag |members $ edn-diff/TwigVal :map member-entries
          :schema $ quote $ Fn RouterView (-> edn-diff/TwigVal)
        'session $ %{} 'CodeEntry
          :code $ quote $ def session
            Session :id 0 :user-id None :nickname None :router router :messages $ {}
          :schema $ quote Session
        'session->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn session->twig-val (s)
            let
                msg-entries $ map
                  map-entries $ :messages s
                  fn (entry)
                    let
                        msg $ :value entry
                        k $ edn-diff/TwigKey :string $ :key entry
                        v $ edn-diff/TwigVal :map $ []
                          edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id msg
                          edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text msg
                      edn-diff/TwigEntry :key k :val v
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :number $ :id s
                edn-diff/twig-entry-tag |user-id $ edn-diff/twig-opt-str $ :user-id s
                edn-diff/twig-entry-tag |nickname $ edn-diff/twig-opt-str $ :nickname s
                edn-diff/twig-entry-tag |router $ router->twig-val $ :router s
                edn-diff/twig-entry-tag |messages $ edn-diff/TwigVal :map msg-entries
          :schema $ quote $ Fn Session (-> edn-diff/TwigVal)
        'store->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn store->twig-val (store)
            let
                user-val $ match (:user store)
                  (:none) (edn-diff/TwigVal :nil)
                  (:some u) (user-view->twig-val u)
                router-val $ match (:router store)
                  (:none) (edn-diff/TwigVal :nil)
                  (:some r) (router-view->twig-val r)
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool $ :logged-in? store
                edn-diff/twig-entry-tag |session $ session->twig-val $ :session store
                edn-diff/twig-entry-tag |reel-length $ edn-diff/TwigVal :number $ :reel-length store
                edn-diff/twig-entry-tag |user user-val
                edn-diff/twig-entry-tag |router router-val
                edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number $ :count store
                edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string $ :color store
          :schema $ quote $ Fn Store (-> edn-diff/TwigVal)
        'timedrop->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn timedrop->twig-val (td)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id td
              edn-diff/twig-entry-tag |time $ edn-diff/TwigVal :number $ :time td
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text td
          :schema $ quote $ Fn Timedrop (-> edn-diff/TwigVal)
        'try-decode-credentials $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-credentials (raw)
            match raw
              (:list items)
                if
                  = 2 $ .len items
                  let?
                      u $ try-edn->string $ .unwrap (.get items 0)
                      p $ try-edn->string $ .unwrap (.get items 1)
                    Result :ok $ assert-type ([] u p) (Tuple String String)
                  Result :err "|Expected 2-element credentials list"
              _ $ Result :err "|Expected credentials list"
          :schema $ quote $ Fn EdnValue
            -> $ Result (Tuple String String) String
        'try-decode-database $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-database (raw)
            let?
                m $ try-edn-map raw
                sessions $ match (edn-get m |sessions)
                  (:none)
                    Result :ok $ assert-type ({}) (Map Number Session)
                  (:some s-edn)
                    let
                        init-sessions $ assert-type
                          Result :ok $ assert-type ({}) (Map Number Session)
                          Result (Map Number Session) String
                      let?
                          s-m $ try-edn-map s-edn
                        foldl (map-entries s-m) init-sessions $ fn (acc entry)
                          let?
                              m-acc acc
                              k $ try-edn->number $ :key entry
                              v $ try-normalize-session $ :value entry
                            Result :ok $ assoc m-acc k v
                users $ match (edn-get m |users)
                  (:none)
                    Result :ok $ assert-type ({}) (Map String User)
                  (:some u-edn)
                    let
                        init-users $ assert-type
                          Result :ok $ assert-type ({}) (Map String User)
                          Result (Map String User) String
                      let?
                          u-m $ try-edn-map u-edn
                        foldl (map-entries u-m) init-users $ fn (acc entry)
                          let?
                              m-acc acc
                              k $ try-edn->string $ :key entry
                              v $ try-decode-user $ :value entry
                            Result :ok $ assoc m-acc k v
                timedrops $ match (edn-get m |timedrops)
                  (:none)
                    Result :ok $ assert-type ({}) (Map String Timedrop)
                  (:some t-edn) (try-decode-timedrop-map t-edn)
              Result :ok $ Db :sessions sessions :users users :timedrops timedrops
          :schema $ quote $ Fn EdnValue
            -> $ Result Db String
        'try-decode-message $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-message (raw)
            let?
                m $ try-edn-map raw
                id-v $ try-edn-req m |id
                id $ try-edn->string id-v
                text-v $ try-edn-req m |text
                text $ try-edn->string text-v
              Result :ok $ Message :id id :text text
          :schema $ quote $ Fn EdnValue
            -> $ Result Message String
        'try-decode-op $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-op (raw)
            match raw
              (:list items)
                if (empty? items) (Result :err "|Expected non-empty operation")
                  let
                      head $ .unwrap $ .get items 0
                      len $ .len items
                      op-name-res $ match head
                        (:tag s) (Result :ok s)
                        (:symbol s) (Result :ok s)
                        _ $ Result :err "|Expected operation tag"
                    let?
                        op-name op-name-res
                      match op-name
                        |session/connect $ Result :ok $ Op :session/connect
                        |session/disconnect $ Result :ok $ Op :session/disconnect
                        |session/remove-message $ if (= 2 len)
                          let
                              payload $ .unwrap $ .get items 1
                            match payload
                              (:string id)
                                Result :ok $ Op :session/remove-message id
                              (:map m)
                                if
                                  every? (keys m)
                                    fn (k)
                                      match k
                                        (:tag _) true
                                        _ false
                                  let?
                                      id-v $ try-edn-req m |id
                                      id $ try-edn->string id-v
                                    Result :ok $ Op :session/remove-message id
                                  Result :err |Invalid-message-removal-payload
                              _ $ Result :err |Invalid-message-removal-payload
                          Result :err |Invalid-message-removal-payload
                        |user/log-in $ if (= 2 len)
                          let?
                              creds $ try-decode-credentials $ .unwrap (.get items 1)
                            Result :ok $ Op :user/log-in creds
                          Result :err "|Expected credentials payload"
                        |user/sign-up $ if (= 2 len)
                          let?
                              creds $ try-decode-credentials $ .unwrap (.get items 1)
                            Result :ok $ Op :user/sign-up creds
                          Result :err "|Expected credentials payload"
                        |user/log-out $ Result :ok $ Op :user/log-out
                        |router/change $ if (= 2 len)
                          let?
                              r $ try-decode-router $ .unwrap (.get items 1)
                            Result :ok $ Op :router/change r
                          Result :err "|Expected router payload"
                        |timedrop/create-one $ if (= 2 len)
                          let?
                              m $ try-edn-map $ .unwrap (.get items 1)
                              time-v $ try-edn-req m |time
                              time $ try-edn->number time-v
                              text-v $ try-edn-req m |text
                              text $ try-edn->string text-v
                            Result :ok $ Op :timedrop/create-one $ TimedropInput :time time :text text
                          Result :err "|Expected timedrop payload"
                        |timedrop/remove-one $ if (= 2 len)
                          let?
                              id $ try-edn->string $ .unwrap (.get items 1)
                            Result :ok $ Op :timedrop/remove-one id
                          Result :err "|Expected timedrop id"
                        |states $ if (= 3 len)
                          let?
                              cursor $ match
                                .unwrap $ .get items 1
                                (:list xs) (Result :ok xs)
                                _ $ Result :err "|Expected cursor list"
                            Result :ok $ Op :states cursor $ .unwrap (.get items 2)
                          Result :err "|Expected states payload"
                        |effect/connect $ Result :ok $ Op :effect/connect
                        |reel/reset $ Result :ok $ Op :reel/reset
                        |reel/merge $ Result :ok $ Op :reel/merge
                        |effect/persist $ Result :ok $ Op :effect/persist
                        _ $ Result :err "|Unsupported operation"
              _ $ Result :err "|Expected operation enum"
          :schema $ quote $ Fn EdnValue
            -> $ Result Op String
        'try-decode-optional-string $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-optional-string (raw)
            match raw
              (:nil) (Result :ok None)
              (:string s)
                Result :ok $ Some s
              _ $ Result :err |Invalid-optional-string
          :schema $ quote $ Fn EdnValue
            -> $ Result (Option String) String
        'try-decode-router $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-router (raw)
            let?
                m $ try-edn-map raw
                name $ match (edn-get m |name)
                  (:some v) (try-edn->tag v)
                  (:none) (Result :ok :home)
                title $ match (edn-get m |title)
                  (:some v) (try-decode-optional-string v)
                  (:none) (Result :ok None)
              let
                  data $ .unwrap-or (edn-get m |data) (EdnValue :nil)
                  sub-router $ .unwrap-or (edn-get m |router) (EdnValue :nil)
                Result :ok $ Router :name name :title title :data data :router sub-router
          :schema $ quote $ Fn EdnValue
            -> $ Result Router String
        'try-decode-timedrop $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-timedrop (raw)
            let?
                m $ try-edn-map raw
                id-v $ try-edn-req m |id
                id $ try-edn->string id-v
                time-v $ try-edn-req m |time
                time $ try-edn->number time-v
                text-v $ try-edn-req m |text
                text $ try-edn->string text-v
              Result :ok $ Timedrop :id id :time time :text text
          :schema $ quote $ Fn EdnValue
            -> $ Result Timedrop String
        'try-decode-timedrop-map $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-timedrop-map (raw)
            let
                init $ assert-type
                  Result :ok $ assert-type ({}) (Map String Timedrop)
                  Result (Map String Timedrop) String
              let?
                  m $ try-edn-map raw
                foldl (map-entries m) init $ fn (acc entry)
                  let?
                      m-acc acc
                      k $ try-edn->string $ :key entry
                      v $ try-decode-timedrop $ :value entry
                    Result :ok $ assoc m-acc k v
          :schema $ quote $ Fn EdnValue
            -> $ Result (Map String Timedrop) String
        'try-decode-user $ %{} 'CodeEntry
          :code $ quote $ defn try-decode-user (raw)
            let?
                m $ try-edn-map raw
                id-v $ try-edn-req m |id
                id $ try-edn->string id-v
                name-v $ try-edn-req m |name
                name $ try-edn->string name-v
                password-v $ try-edn-req m |password
                password $ try-edn->string password-v
                nickname $ match (edn-get m |nickname)
                  (:some v) (try-decode-optional-string v)
                  (:none) (Result :ok None)
                avatar $ match (edn-get m |avatar)
                  (:some v) (try-decode-optional-string v)
                  (:none) (Result :ok None)
              Result :ok $ User :id id :name name :password password :nickname nickname :avatar avatar
          :schema $ quote $ Fn EdnValue
            -> $ Result User String
        'try-edn->number $ %{} 'CodeEntry
          :code $ quote $ defn try-edn->number (v)
            match v
              (:number n) (Result :ok n)
              _ $ Result :err "|Expected number"
          :schema $ quote $ Fn EdnValue
            -> $ Result Number String
        'try-edn->string $ %{} 'CodeEntry
          :code $ quote $ defn try-edn->string (v)
            match v
              (:string s) (Result :ok s)
              _ $ Result :err "|Expected string"
          :schema $ quote $ Fn EdnValue
            -> $ Result String String
        'try-edn->tag $ %{} 'CodeEntry
          :code $ quote $ defn try-edn->tag (v)
            match v
              (:tag s)
                Result :ok $ to-tag s
              _ $ Result :err "|Expected tag"
          :schema $ quote $ Fn EdnValue
            -> $ Result Tag String
        'try-edn-map $ %{} 'CodeEntry
          :code $ quote $ defn try-edn-map (raw)
            match raw
              (:map m) (Result :ok m)
              _ $ Result :err "|Expected EdnValue map"
          :schema $ quote $ Fn EdnValue
            -> $ Result (Map EdnValue EdnValue) String
        'try-edn-req $ %{} 'CodeEntry
          :code $ quote $ defn try-edn-req (m key)
            match
              get m $ EdnValue :tag key
              (:some v) (Result :ok v)
              (:none)
                Result :err $ str "|Missing field: :" key
          :schema $ quote $ Fn (Map EdnValue EdnValue) String
            -> $ Result EdnValue String
        'try-normalize-session $ %{} 'CodeEntry
          :code $ quote $ defn try-normalize-session (raw)
            let?
                m $ try-edn-map raw
                id-v $ try-edn-req m |id
                id $ try-edn->number id-v
                user-id $ match (edn-get m |user-id)
                  (:some v) (try-decode-optional-string v)
                  (:none) (Result :ok None)
                nickname $ match (edn-get m |nickname)
                  (:some v) (try-decode-optional-string v)
                  (:none) (Result :ok None)
                route $ match (edn-get m |router)
                  (:some r) (try-decode-router r)
                  (:none) (Result :ok router)
                messages $ match (edn-get m |messages)
                  (:none)
                    Result :ok $ assert-type ({}) (Map String Message)
                  (:some msgs-edn)
                    let
                        init-msgs $ assert-type
                          Result :ok $ assert-type ({}) (Map String Message)
                          Result (Map String Message) String
                      let?
                          msgs-m $ try-edn-map msgs-edn
                        foldl (map-entries msgs-m) init-msgs $ fn (acc entry)
                          let?
                              m-acc acc
                              k $ try-edn->string $ :key entry
                              v $ try-decode-message $ :value entry
                            Result :ok $ assoc m-acc k v
              Result :ok $ Session :id id :user-id user-id :nickname nickname :router route :messages messages
          :schema $ quote $ Fn EdnValue
            -> $ Result Session String
        'try-parse-op-text $ %{} 'CodeEntry
          :code $ quote $ defn try-parse-op-text (raw)
            let
                normalized-res $ normalize-wire-op-text raw
              let?
                  normalized normalized-res
                match (edn:parse normalized)
                  (:ok value) (try-decode-op value)
                  (:err msg) (Result :err msg)
          :schema $ quote $ Fn String
            -> $ Result Op String
          :tests $ [] $ %{} 'TestEntry (:name |wire-frame-and-nominal-roundtrip)
            :code $ quote $ let
                creds $ assert-type ([] |alice |secret) (Tuple String String)
                login-op $ app.schema/Op :user/log-in creds
                signup-op $ app.schema/Op :user/sign-up creds
                logout-op $ app.schema/Op :user/log-out
                create-op $ app.schema/Op :timedrop/create-one $ app.schema/TimedropInput :time 1200 :text |note
                dismiss-op $ app.schema/Op :session/remove-message |msg-1
              assert= (Result :ok login-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op-frame login-op
              assert= (Result :ok login-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op login-op
              assert= (Result :ok signup-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op-frame signup-op
              assert= (Result :ok signup-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op signup-op
              assert= (Result :ok logout-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op-frame logout-op
              assert= (Result :ok logout-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op logout-op
              assert= (Result :ok create-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op-frame create-op
              assert= (Result :ok create-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op create-op
              assert= (Result :ok dismiss-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op-frame dismiss-op
              assert= (Result :ok dismiss-op)
                app.schema/try-parse-op-text $ format-cirru-edn $ app.schema/encode-op dismiss-op
        'user-view->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn user-view->twig-val (u)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id u
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :string $ :name u
              edn-diff/twig-entry-tag |nickname $ edn-diff/twig-opt-str $ :nickname u
              edn-diff/twig-entry-tag |avatar $ edn-diff/twig-opt-str $ :avatar u
          :schema $ quote $ Fn UserView (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema $ :require (recollect.edn-diff :as edn-diff) (wss.wire :as wss-wire)
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :code $ quote $ defref *client-caches ({})
          :schema $ quote $ Ref (Map Number edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry
          :code $ quote $ defref *initial-db
            if (path-exists? storage-file)
              match
                .read-text $ FsPath :value storage-file
                (:ok content) (parse-database content)
                (:err message) (raise message)
              , schema/database
          :schema $ quote $ Ref schema/Db
        '*reader-reel $ %{} 'CodeEntry
          :code $ quote $ defref *reader-reel @*reel
          :schema $ quote $ Ref (ReelState schema/Db)
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel
            ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :schema $ quote $ Ref (ReelState schema/Db)
        '*sync-pending? $ %{} 'CodeEntry
          :code $ quote $ defref *sync-pending? false
          :schema $ quote $ Ref Bool
        '*tasks $ %{} 'CodeEntry
          :code $ quote $ defref *tasks ([])
          :schema $ quote $ Ref (List FfiTask)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op sid)
            match op
              (:effect/persist)
                when config/dev? $ persist-db!
              _ $ when
                or config/dev? $ match op
                  (:reel/reset) false
                  (:reel/merge) false
                  _ true
                let
                    previous @*reel
                    op-id $ generate-id!
                    op-time $ get-timestamp $ get-time!
                    next $ reel-reducer previous updater op sid op-id op-time config/dev?
                  when config/dev? $ println |Dispatch! sid
                  reset! *reel $ match op
                    (:reel/reset)
                      assoc next :db $ assoc (:db next) :sessions $ :sessions (:db previous)
                    _ next
            , &unit
          :schema $ quote $ Fn schema/Op Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry
          :code $ quote $ defn get-backup-path! ()
            let
                now $ calcit.std.date/extract-time $ get-time!
              join-path $ [] calcit-dirname |backups
                str $ .unwrap $ get now :month
                str
                  .unwrap $ get now :day
                  , |-snapshot.cirru
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            identity @*reader-reel
            let
                port $ .fold (get-env |port)
                  fn () $ :port config/site
                  fn (raw)
                    .unwrap-or (parse-float raw) (:port config/site)
                server $ run-server! port
                render-timer $ set-interval! 200 $ fn () (render-loop!)
                persist-timer $ set-interval! 600000 $ fn () (persist-db!)
              reset! *tasks $ [] server render-timer persist-timer
              println "|Server started on port:" port
            on-control-c on-exit!
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry
          :code $ quote $ defn on-exit! ()
            .foldl @*tasks &unit $ fn (acc task) (.cancel! task)
            reset! *tasks $ []
            persist-db!
            quit! 0
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'parse-database $ %{} 'CodeEntry
          :code $ quote $ defn parse-database (content)
            match (try-parse-cirru-edn-as content 'app.schema/Db)
              (:ok db) db
              (:err _)
                match (edn:parse content)
                  (:ok edn-v) (schema/decode-database edn-v)
                  (:err msg) (raise msg)
          :schema $ quote $ Fn String (-> schema/Db)
          :tests $ [] $ %{} 'TestEntry
            :name |nominal-archive-roundtrip-preserves-open-route-data
            :code $ quote $ let
                route-data $ EdnValue :map $ {}
                    EdnValue :tag |legacy
                    EdnValue :list $ [] (EdnValue :number 1) (EdnValue :string |two)
                route $ assoc schema/router :data route-data
                session $ -> schema/session (assoc :id 7) (assoc :router route)
                db $ -> schema/database
                  assoc :sessions $ {} $ 7 session
                  assoc :timedrops $ {} $ |t (schema/Timedrop :id |t :time 1000 :text |first)
                restored $ parse-database $ format-cirru-edn db
              assert= db restored
            :tags $ #{} :migration :unit
        'parse-op $ %{} 'CodeEntry
          :code $ quote $ defn parse-op (content) (schema/parse-op-text content)
          :schema $ quote $ Fn String (-> schema/Op)
        'persist-db! $ %{} 'CodeEntry
          :code $ quote $ defn persist-db! ()
            let
                content $ format-cirru-edn $ assoc (:db @*reel) :sessions ({})
              check-write-file! storage-file content
              check-write-file! (get-backup-path!) content
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            when (not config/dev?) (raise |Reloading-only-happens-in-dev-mode)
            reset! *reader-reel @*reel
            sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            when
              or @*sync-pending? $ not $ identical? @*reader-reel @*reel
              reset! *sync-pending? false
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (data)
                match data
                  (:connect sid)
                    dispatch! (schema/Op :session/connect) sid
                  (:message sid content)
                    dispatch! (parse-op content) sid
                  (:disconnect sid)
                    do (swap! *client-caches dissoc sid)
                      dispatch! (schema/Op :session/disconnect) sid
                  (:blob sid payload) (eprintln |Unsupported-binary-message sid)
                , &unit
              Some $ .unwrap-or (get-env |TIMEDROPS_BIND_ADDRESS) |0.0.0.0
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry
          :code $ quote $ def storage-file
            if (empty? calcit-dirname) (:storage-file config/site)
              str calcit-dirname |/ $ :storage-file config/site
          :schema $ quote String
        'sync-client! $ %{} 'CodeEntry
          :code $ quote $ defn sync-client! (sid reel)
            when (identical? reel @*reader-reel)
              match
                get
                  :sessions $ :db reel
                  , sid
                (:none) (swap! *client-caches dissoc sid)
                (:some session)
                  let
                      next $ twig-container (:db reel) session $ :records reel
                      next-twig $ schema/store->twig-val next
                    match
                      edn-diff/diff-client-twig (get @*client-caches sid) next-twig
                      (:none) &unit
                      (:some frame)
                        match (wss-send! sid frame)
                          (:accepted) (swap! *client-caches assoc sid next-twig)
                          (:backpressured) (reset! *sync-pending? true)
                          (:closed) (swap! *client-caches dissoc sid)
                          (:too-large) (eprintln |Patch-exceeds-WebSocket-message-limit sid)
            , &unit
          :schema $ quote $ Fn Number (ReelState schema/Db) (-> Unit) (:features :io :state)
        'sync-clients! $ %{} 'CodeEntry
          :code $ quote $ defn sync-clients! (reel)
            wss-each! $ fn (sid) (sync-client! sid reel)
            , &unit
          :schema $ quote $ Fn (ReelState schema/Db) (-> Unit) (:features :io :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.server $ :require (app.schema :as schema)
          app.updater :refer $ updater
          cumulo-reel.core :refer $ ReelState reel-reducer
          app.config :as config
          app.twig.container :refer $ twig-container
          recollect.edn-diff :as edn-diff
          wss.core :refer $ wss-serve! wss-send! wss-each!
          app.$meta :refer $ calcit-dirname
          calcit.std.fs :refer $ path-exists? check-write-file!
          calcit.std.time :refer $ set-interval!
          calcit.std.date :refer $ get-time! get-timestamp extract-time
          calcit.std.path :refer $ join-path
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'LinkStyleValue $ %{} 'CodeEntry
          :code $ quote $ defunion LinkStyleValue Tag String
          :schema $ quote UnionDef
        'link $ %{} 'CodeEntry
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :schema $ quote $ Map Tag LinkStyleValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.style $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry
          :code $ quote $ defn twig-container (db session records)
            let
                maybe-user $ match (:user-id session)
                  (:none) None
                  (:some id)
                    get (:users db) id
                user-view $ .map maybe-user $ fn (user) (twig-user user)
                route $ :router session
                route-view $ .map maybe-user $ fn (user)
                  schema/RouterView :name (:name route) :timedrops
                    if
                      = :home $ :name route
                      :timedrops db
                      {}
                    , :members $ if
                      = :profile $ :name route
                      twig-members (:sessions db) (:users db)
                      {}
              schema/Store :logged-in? (.some? maybe-user) :session session :reel-length (.len records) :user user-view :router route-view :count
                .len $ :sessions db
                , :color $ rand-hex-color!
          :schema $ quote $ Fn schema/Db schema/Session (List HistoryEntry) (-> schema/Store) (:generics HistoryEntry) (:features :io)
          :tests $ [] $ %{} 'TestEntry
            :name |projection-keeps-domain-model-and-hides-password
            :code $ quote $ let
                user $ schema/User :id |u :name |Ada :nickname (Some |Ada) :avatar None :password |hash
                session $ assoc (assoc schema/session :id 7) :user-id $ Some |u
                db $ assoc
                  assoc schema/database :users $ {} $ |u user
                  , :sessions $ {} (7 session)
                store $ twig-container db session $ []
              assert= true $ :logged-in? store
              assert= |Ada $ :name $ .unwrap (:user store)
              assert= 1 $ :count store
              assert= |u $ :id $ .unwrap (:user store)
              assert=
                schema/UserView :id |u :name |Ada :nickname (Some |Ada) :avatar None
                .unwrap $ :user store
            :tags $ #{} :migration :unit
        'twig-members $ %{} 'CodeEntry
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (sid session)
              MapEntryDecision :keep sid $ match (:user-id session)
                (:none) None
                (:some id)
                  match (get users id)
                    (:none) None
                    (:some user)
                      Some $ :name user
          :schema $ quote $ Fn (Map Number schema/Session) (Map String schema/User)
            -> $ Map Number $ Option String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.container $ :require (app.schema :as schema)
          app.twig.user :refer $ twig-user
          calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry
          :code $ quote $ defn twig-user (user)
            schema/UserView :id (:id user) :name (:name user) :nickname (:nickname user) :avatar $ :avatar user
          :schema $ quote $ Fn schema/User (-> schema/UserView)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.user $ :require (app.schema :as schema)
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (:session/connect) (session/connect db sid op-id op-time)
              (:session/disconnect) (session/disconnect db sid op-id op-time)
              (:session/remove-message id) (session/remove-message db id sid op-id op-time)
              (:user/log-in credentials) (user/log-in db credentials sid op-id op-time)
              (:user/sign-up credentials) (user/sign-up db credentials sid op-id op-time)
              (:user/log-out) (user/log-out db sid op-id op-time)
              (:router/change route) (router/change db route sid op-id op-time)
              (:timedrop/create-one input) (timedrop/create-one db input sid op-id op-time)
              (:timedrop/remove-one id) (timedrop/remove-one db id sid op-id op-time)
              (:states cursor state) db
              (:effect/connect) db
              (:reel/reset) db
              (:reel/merge) db
              (:effect/persist) db
          :schema $ quote $ Fn schema/Db schema/Op Number String Number (-> schema/Db)
          :tests $ []
            %{} 'TestEntry (:name |domain-create-remove-and-session-lifecycle)
              :code $ quote $ let
                  connected $ updater schema/database (schema/Op :session/connect) 7 |connect 1
                  created $ updater connected
                    schema/Op :timedrop/create-one $ schema/TimedropInput :time 1000 :text |first
                    , 7 |t 2
                  timedrop-value $ .unwrap $ get (:timedrops created) |t
                  removed $ updater created (schema/Op :timedrop/remove-one |t) 7 |remove 3
                  disconnected $ updater removed (schema/Op :session/disconnect) 7 |disconnect 4
                assert= 7 $ :id $ .unwrap
                  get (:sessions connected) 7
                assert= |first $ :text timedrop-value
                assert= 1000 $ :time timedrop-value
                assert= None $ get (:timedrops removed) |t
                assert= None $ get (:sessions disconnected) 7
              :tags $ #{} :migration :unit
            %{} 'TestEntry (:name |signup-login-logout-and-private-password)
              :code $ quote $ let
                  connected $ updater schema/database (schema/Op :session/connect) 7 |connect 1
                  registered $ updater connected
                    schema/Op :user/sign-up $ assert-type ([] |Ada |secret) (Tuple String String)
                    , 7 |u 2
                  logged-out $ updater registered (schema/Op :user/log-out) 7 |logout 3
                  wrong $ updater logged-out
                    schema/Op :user/log-in $ assert-type ([] |Ada |wrong) (Tuple String String)
                    , 7 |wrong 4
                  logged-in $ updater wrong
                    schema/Op :user/log-in $ assert-type ([] |Ada |secret) (Tuple String String)
                    , 7 |login 5
                assert= (Some |u)
                  :user-id $ .unwrap $ get (:sessions registered) 7
                assert= None $ :user-id $ .unwrap
                  get (:sessions logged-out) 7
                assert= None $ :user-id $ .unwrap
                  get (:sessions wrong) 7
                assert= 1 $ .len $ :messages
                  .unwrap $ get (:sessions wrong) 7
                assert= (Some |u)
                  :user-id $ .unwrap $ get (:sessions logged-in) 7
              :tags $ #{} :migration :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.schema :as schema) (app.updater.timedrop :as timedrop)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry
          :code $ quote $ defn change (db route sid op-id op-time)
            session/update-session db sid $ fn (current) (assoc current :router route)
          :schema $ quote $ Fn app.schema/Db app.schema/Router Number String Number (-> app.schema/Db)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.router $ :require (app.updater.session :as session)
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'add-message $ %{} 'CodeEntry
          :code $ quote $ defn add-message (db sid id text)
            update-session db sid $ fn (session)
              assoc session :messages $ assoc (:messages session) id $ schema/Message :id id :text text
          :schema $ quote $ Fn schema/Db Number String String (-> schema/Db)
        'connect $ %{} 'CodeEntry
          :code $ quote $ defn connect (db sid op-id op-time)
            assoc db :sessions $ assoc (:sessions db) sid $ assoc schema/session :id sid
          :schema $ quote $ Fn schema/Db Number String Number (-> schema/Db)
        'disconnect $ %{} 'CodeEntry
          :code $ quote $ defn disconnect (db sid op-id op-time)
            assoc db :sessions $ dissoc (:sessions db) sid
          :schema $ quote $ Fn schema/Db Number String Number (-> schema/Db)
        'remove-message $ %{} 'CodeEntry
          :code $ quote $ defn remove-message (db message-id sid op-id op-time)
            update-session db sid $ fn (session)
              assoc session :messages $ dissoc (:messages session) message-id
          :schema $ quote $ Fn schema/Db String Number String Number (-> schema/Db)
        'update-session $ %{} 'CodeEntry
          :code $ quote $ defn update-session (db sid f)
            match
              get (:sessions db) sid
              (:some session)
                assoc db :sessions $ assoc (:sessions db) sid $ f session
              (:none) db
          :schema $ quote $ Fn schema/Db Number
            Fn schema/Session $ -> schema/Session
            -> schema/Db
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.session $ :require (app.schema :as schema)
    'app.updater.timedrop $ %{} 'FileEntry
      :defs $ {}
        'create-one $ %{} 'CodeEntry
          :code $ quote $ defn create-one (db input sid op-id op-time)
            assoc db :timedrops $ assoc (:timedrops db) op-id $ schema/Timedrop :id op-id :time (:time input) :text (:text input)
          :schema $ quote $ Fn schema/Db schema/TimedropInput Number String Number (-> schema/Db)
        'remove-one $ %{} 'CodeEntry
          :code $ quote $ defn remove-one (db id sid op-id op-time)
            assoc db :timedrops $ dissoc (:timedrops db) id
          :schema $ quote $ Fn schema/Db String Number String Number (-> schema/Db)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.timedrop $ :require (app.schema :as schema)
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'find-user $ %{} 'CodeEntry
          :code $ quote $ defn find-user (db username)
            find
              map-list-kv (:users db)
                fn (id user) user
              fn (user)
                = username $ :name user
          :schema $ quote $ Fn schema/Db String
            -> $ Option schema/User
        'log-in $ %{} 'CodeEntry
          :code $ quote $ defn log-in (db credentials sid op-id op-time)
            let
                username $ nth credentials 0
                password $ nth credentials 1
              match (find-user db username)
                (:some user)
                  if
                    = (md5 password) (:password user)
                    session/update-session db sid $ fn (current)
                      assoc current :user-id $ Some $ :id user
                    session/add-message db sid op-id $ str "|Wrong password for " username
                (:none)
                  session/add-message db sid op-id $ str "|No user named: " username
          :schema $ quote $ Fn schema/Db (Tuple String String) Number String Number (-> schema/Db)
        'log-out $ %{} 'CodeEntry
          :code $ quote $ defn log-out (db sid op-id op-time)
            session/update-session db sid $ fn (current) (assoc current :user-id None)
          :schema $ quote $ Fn schema/Db Number String Number (-> schema/Db)
        'sign-up $ %{} 'CodeEntry
          :code $ quote $ defn sign-up (db credentials sid op-id op-time)
            let
                username $ nth credentials 0
                password $ nth credentials 1
              match (find-user db username)
                (:some user)
                  session/add-message db sid op-id $ str "|Name is taken: " username
                (:none)
                  let
                      new-user $ schema/User :id op-id :name username :nickname (Some username) :avatar None :password $ md5 password
                      next-db $ assoc db :users $ assoc (:users db) op-id new-user
                    session/update-session next-db sid $ fn (current)
                      assoc current :user-id $ Some op-id
          :schema $ quote $ Fn schema/Db (Tuple String String) Number String Number (-> schema/Db)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.user $ :require
          calcit.std.hash :refer $ md5
          app.schema :as schema
          app.updater.session :as session
    'app.wasi-host $ %{} 'FileEntry
      :defs $ {}
        '*ctrl-c-task $ %{} 'CodeEntry (:doc "|Signal listener task handle")
          :code $ quote $ defref *ctrl-c-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        '*host-task $ %{} 'CodeEntry (:doc "|Running WASI realtime host task handle")
          :code $ quote $ defref *host-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        'env-port $ %{} 'CodeEntry
          :doc "|Read TCP listen port from PORT or port environment variable"
          :code $ quote $ defn env-port (default-port)
            match (get-env |PORT)
              (:some raw)
                .unwrap-or (parse-float raw) default-port
              (:none)
                match (get-env |port)
                  (:some raw)
                    .unwrap-or (parse-float raw) default-port
                  (:none) default-port
          :schema $ quote $ Fn Number (-> Number) (:features :io)
        'env-str $ %{} 'CodeEntry (:doc "|Read environment variable string with fallback")
          :code $ quote $ defn env-str (name default-val)
            .unwrap-or (get-env name) default-val
          :schema $ quote $ Fn String String (-> String) (:features :io)
        'main! $ %{} 'CodeEntry
          :doc "|Start Timedrops WASI realtime component server via calcit-wss"
          :code $ quote $ defn main! ()
            let
                component-path $ env-str |TIMEDROPS_COMPONENT |.calcit/wasi-out/program.wasm
                storage-path $ env-str |TIMEDROPS_STORAGE $ :storage-file config/site
                host $ env-str |HOST |127.0.0.1
                port $ env-port $ :port config/site
                cfg $ RealtimeHostConfig :component-path component-path :storage-path (Some storage-path) :host host :port port :max-memory-bytes 16777216
                task $ wss-serve-realtime-component! cfg $ fn (event)
                  match event
                    (:listening ws-url health-url)
                      do (println "|Timedrops WASI host listening on" ws-url health-url |storage: storage-path) &unit
                    (:snapshot-saved count) (println "|Timedrops snapshot saved:" count)
                    (:error msg)
                      do
                        match (deref *ctrl-c-task)
                          (:some ct) (.cancel-with! ct :host-error)
                          (:none) &unit
                        raise msg
                ctrl-task $ on-ctrl-c! on-exit!
              reset! *host-task $ Some task
              reset! *ctrl-c-task $ Some ctrl-task
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'on-exit! $ %{} 'CodeEntry (:doc "|Gracefully cancel WASI host on Ctrl-C")
          :code $ quote $ defn on-exit! ()
            match (deref *host-task)
              (:some t) (.cancel-with! t :ctrl-c)
              (:none) &unit
            match (deref *ctrl-c-task)
              (:some ct) (.cancel-with! ct :ctrl-c)
              (:none) &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub")
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry
        :doc "|Pure Calcit host launcher for Timedrops calcit:realtime@0.1.0 WASI component via wss.wasi"
        :code $ quote $ ns app.wasi-host
          :require (app.config :as config)
            calcit.std.process :refer $ on-ctrl-c!
            wss.wasi :refer $ wss-serve-realtime-component! RealtimeHostConfig
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Result of applying one operation to TimedropsDb, flagging whether persisted storage changed"
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/TimedropsDb) (:dirty Bool)
          :schema $ quote StructDef
        'TimedropDraft $ %{} 'CodeEntry (:doc "|Wire payload for creating a timedrop entry")
          :code $ quote $ defstruct TimedropDraft (:time Number) (:text String)
          :schema $ quote StructDef
        'TimedropRecord $ %{} 'CodeEntry (:doc "|Closed timedrop record stored in TimedropsDb")
          :code $ quote $ defstruct TimedropRecord (:id String) (:time Number) (:text String)
          :schema $ quote StructDef
        'TimedropsDb $ %{} 'CodeEntry
          :doc "|Closed root application database state for Timedrops"
          :code $ quote $ defstruct TimedropsDb
            :sessions $ Map Number cumulo-reel.realtime/SessionRecord
            :users $ Map String cumulo-reel.realtime/UserRecord
            :timedrops $ Map String app.wasi-model/TimedropRecord
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry
          :doc "|Closed client wire operation matching Timedrops ws-edn protocol"
          :code $ quote $ defenum WireOp (:session/remove-message String) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change cumulo-reel.realtime/RouterState) (:timedrop/create-one app.wasi-model/TimedropDraft) (:timedrop/remove-one String)
          :schema $ quote EnumDef
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in TimedropsDb")
          :code $ quote $ defn apply-connect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ assoc (:sessions db) sid $ cr/empty-session sid
              , :dirty false
          :schema $ quote $ Fn TimedropsDb Number (-> ApplyOutcome)
        'apply-disconnect $ %{} 'CodeEntry (:doc "|Remove a closed session from TimedropsDb")
          :code $ quote $ defn apply-disconnect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ dissoc (:sessions db) sid
              , :dirty false
          :schema $ quote $ Fn TimedropsDb Number (-> ApplyOutcome)
        'apply-session-remove-message $ %{} 'CodeEntry (:doc "|Dismiss a feedback message from session")
          :code $ quote $ defn apply-session-remove-message (db mid sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :messages $ dissoc (:messages sess) mid
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn TimedropsDb String Number (-> ApplyOutcome)
        'apply-timedrop-create $ %{} 'CodeEntry (:doc "|Create a new TimedropRecord in TimedropsDb")
          :code $ quote $ defn apply-timedrop-create (db draft op-id)
            let
                td $ TimedropRecord :id op-id :time (:time draft) :text $ :text draft
              ApplyOutcome :db
                assoc db :timedrops $ assoc (:timedrops db) op-id td
                , :dirty true
          :schema $ quote $ Fn TimedropsDb TimedropDraft String (-> ApplyOutcome)
        'apply-timedrop-remove $ %{} 'CodeEntry (:doc "|Remove a TimedropRecord by id from TimedropsDb")
          :code $ quote $ defn apply-timedrop-remove (db tid)
            ApplyOutcome :db
              assoc db :timedrops $ dissoc (:timedrops db) tid
              , :dirty true
          :schema $ quote $ Fn TimedropsDb String (-> ApplyOutcome)
        'apply-user-log-in $ %{} 'CodeEntry
          :doc "|Authenticate session against stored user and calcit.std.pure/md5 password digest"
          :code $ quote $ defn apply-user-log-in (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ match
                  cr/find-user-by-name (:users db) username
                  (:none)
                    assoc sess :messages $ assoc (:messages sess) op-id $ cr/MessageRecord :id op-id :text (&str:concat "|No user named: " username)
                  (:some user)
                    if
                      &= (std-pure/md5 password) (:password user)
                      assoc sess :user-id $ Some $ :id user
                      assoc sess :messages $ assoc (:messages sess) op-id $ cr/MessageRecord :id op-id :text (&str:concat "|Wrong password for " username)
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn TimedropsDb String String Number String (-> ApplyOutcome)
        'apply-user-log-out $ %{} 'CodeEntry (:doc "|Clear authenticated user on session")
          :code $ quote $ defn apply-user-log-out (db sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :user-id None
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn TimedropsDb Number (-> ApplyOutcome)
        'apply-user-sign-up $ %{} 'CodeEntry
          :doc "|Register a new user with calcit.std.pure/md5 digest"
          :code $ quote $ defn apply-user-sign-up (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
              match
                cr/find-user-by-name (:users db) username
                (:some _)
                  let
                      next-sess $ assoc sess :messages $ assoc (:messages sess) op-id
                        cr/MessageRecord :id op-id :text $ &str:concat "|Name is taken: " username
                    ApplyOutcome :db
                      assoc db :sessions $ assoc (:sessions db) sid next-sess
                      , :dirty false
                (:none)
                  let
                      new-user $ cr/UserRecord :id op-id :name username :nickname (Some username) :avatar None :password $ std-pure/md5 password
                      next-sess $ assoc sess :user-id $ Some op-id
                      next-sessions $ assoc (:sessions db) sid next-sess
                      next-users $ assoc (:users db) op-id new-user
                      next-db $ TimedropsDb :sessions next-sessions :users next-users :timedrops $ :timedrops db
                    ApplyOutcome :db next-db :dirty true
          :schema $ quote $ Fn TimedropsDb String String Number String (-> ApplyOutcome)
        'apply-wire-op $ %{} 'CodeEntry
          :doc "|Apply closed WireOp to TimedropsDb returning ApplyOutcome"
          :code $ quote $ defn apply-wire-op (db op sid op-id _op-time)
            match op
              (:session/remove-message id) (apply-session-remove-message db id sid)
              (:user/log-in username password) (apply-user-log-in db username password sid op-id)
              (:user/sign-up username password) (apply-user-sign-up db username password sid op-id)
              (:user/log-out) (apply-user-log-out db sid)
              (:router/change router)
                let
                    sess $ .unwrap-or
                      &map:get (:sessions db) sid
                      cr/empty-session sid
                    next-sess $ assoc sess :router router
                  ApplyOutcome :db
                    assoc db :sessions $ assoc (:sessions db) sid next-sess
                    , :dirty false
              (:timedrop/create-one draft) (apply-timedrop-create db draft op-id)
              (:timedrop/remove-one tid) (apply-timedrop-remove db tid)
          :schema $ quote $ Fn TimedropsDb WireOp Number String Number (-> ApplyOutcome)
        'apply-wire-op-db $ %{} 'CodeEntry
          :doc "|Pure TimedropsDb reducer adapter compatible with cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defn apply-wire-op-db (db op sid op-id op-time)
            :db $ apply-wire-op db op sid op-id op-time
          :schema $ quote $ Fn TimedropsDb WireOp Number String Number (-> TimedropsDb)
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty TimedropsDb")
          :code $ quote $ defn empty-db ()
            TimedropsDb :sessions ({}) :users ({}) :timedrops $ {}
          :schema $ quote $ Fn (-> TimedropsDb)
        'fmt-db-snapshot $ %{} 'CodeEntry
          :doc "|Format TimedropsDb users and timedrops into timedrops.cirru compatible Cirru EDN"
          :code $ quote $ defn fmt-db-snapshot (db)
            let
                user-entries $ &map:fold-kv (:users db) ([])
                  fn (acc uid u)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str uid)
                      &str:concat "| " $ &str:concat (fmt-user-record u) "|)"
                users-body $ if
                  &= (&list:count user-entries) 0
                  , "|({})" $ &str:concat "|({} "
                    &str:concat (cirru/join-spaces user-entries) "|)"
              cirru/cat $ [] "|{} (:sessions ({})) (:users " users-body "|) (:timedrops "
                fmt-timedrop-map $ :timedrops db
                , "|)\n"
          :schema $ quote $ Fn TimedropsDb (-> String)
        'fmt-timedrop $ %{} 'CodeEntry (:doc "|Format TimedropRecord as plain {} Cirru EDN map")
          :code $ quote $ defn fmt-timedrop (t)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id t
              , "|) (:time "
                cirru/fmt-num $ :time t
                , "|) (:text "
                  cirru/fmt-str $ :text t
                  , "|))"
          :schema $ quote $ Fn TimedropRecord (-> String)
        'fmt-timedrop-map $ %{} 'CodeEntry
          :doc "|Format Map String TimedropRecord as plain {} Cirru EDN map"
          :code $ quote $ defn fmt-timedrop-map (m)
            let
                entries $ &map:fold-kv m ([])
                  fn (acc k t)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str k)
                      &str:concat "| " $ &str:concat (fmt-timedrop t) "|)"
              if
                &= (&list:count entries) 0
                , "|({})" $ &str:concat "|({} " $ &str:concat (cirru/join-spaces entries) "|)"
          :schema $ quote $ Fn (Map String TimedropRecord) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format UserRecord as plain {} Cirru EDN map for persistence"
          :code $ quote $ defn fmt-user-record (u)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id u
              , "|) (:name "
                cirru/fmt-str $ :name u
                , "|) (:nickname "
                  cirru/fmt-opt-str $ :nickname u
                  , "|) (:avatar "
                    cirru/fmt-opt-str $ :avatar u
                    , "|) (:password "
                      cirru/fmt-str $ :password u
                      , "|))"
          :schema $ quote $ Fn cr/UserRecord (-> String)
        'parse-credentials-pair $ %{} 'CodeEntry
          :doc "|Decode [username password] pair from EdnDoc index"
          :code $ quote $ defn parse-credentials-pair (doc idx)
            match (cirru/as-vec doc idx)
              (:err msg) (Result :err msg)
              (:ok xs)
                if
                  &< (&list:count xs) 2
                  Result :err "|Credentials list requires username and password"
                  match
                    cirru/as-string doc $ &list:nth xs 0
                    (:err msg) (Result :err msg)
                    (:ok u)
                      match
                        cirru/as-string doc $ &list:nth xs 1
                        (:err msg) (Result :err msg)
                        (:ok p)
                          Result :ok $ cr/CredentialsPair :username u :password p
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/CredentialsPair String
        'parse-db-snapshot $ %{} 'CodeEntry
          :doc "|Parse timedrops.cirru Cirru EDN text into closed TimedropsDb"
          :code $ quote $ defn parse-db-snapshot (raw)
            if
              &= (trim raw) |
              Result :ok $ empty-db
              match (cirru/parse-cirru-edn-doc raw)
                (:err msg) (Result :err msg)
                (:ok doc)
                  let
                      users? $ match
                        cirru/map-get-tag doc (:root doc) |users
                        (:none)
                          Result :ok $ {}
                        (:some users-idx)
                          match (cirru/map-pairs doc users-idx)
                            (:err msg) (Result :err msg)
                            (:ok pairs)
                              parse-users-loop doc pairs 0 (&list:count pairs) ({})
                      tds? $ match
                        cirru/map-get-tag doc (:root doc) |timedrops
                        (:none)
                          Result :ok $ {}
                        (:some tds-idx)
                          match (cirru/map-pairs doc tds-idx)
                            (:err msg) (Result :err msg)
                            (:ok pairs)
                              parse-timedrops-loop doc pairs 0 (&list:count pairs) ({})
                    match users?
                      (:err msg) (Result :err msg)
                      (:ok users)
                        match tds?
                          (:err msg) (Result :err msg)
                          (:ok tds)
                            Result :ok $ TimedropsDb :sessions ({}) :users users :timedrops tds
          :schema $ quote $ Fn String
            -> $ Result TimedropsDb String
          :tests $ [] $ %{} 'TestEntry (:name |roundtrips-users-and-timedrops)
            :code $ quote $ let
                user $ cumulo-reel.realtime/UserRecord :id |u1 :name |alice :nickname (Some |Alice) :avatar None :password $ calcit.std.pure/md5 |secret
                td $ app.wasi-model/TimedropRecord :id |t1 :time 1700000000000 :text "|First drop"
                users-m $ {} $ |u1 user
                tds-m $ {} $ |t1 td
                db $ app.wasi-model/TimedropsDb :sessions ({}) :users users-m :timedrops tds-m
                txt $ app.wasi-model/fmt-db-snapshot db
                restored $ .unwrap $ app.wasi-model/parse-db-snapshot txt
              assert= 1 $ &map:count $ :users restored
              assert= 1 $ &map:count $ :timedrops restored
              assert= (Some td)
                &map:get (:timedrops restored) |t1
        'parse-reel-op $ %{} 'CodeEntry
          :doc "|Parse ws-edn Cirru EDN string into cumulo-reel.core/ReelOp WireOp"
          :code $ quote $ defn parse-reel-op (wire-edn)
            match (cirru/parse-cirru-edn-doc wire-edn)
              (:err msg) (Result :err msg)
              (:ok doc)
                match
                  cirru/as-tuple doc $ :root doc
                  (:err msg) (Result :err msg)
                  (:ok items)
                    if
                      &< (&list:count items) 1
                      Result :err "|Wire operation tuple requires tag"
                      match
                        cirru/as-tag doc $ &list:nth items 0
                        (:err msg) (Result :err msg)
                        (:ok tag)
                          cond
                              &= tag |reel/reset
                              Result :ok $ cumulo-reel.core/ReelOp :reset
                            (&= tag |reel/merge)
                              Result :ok $ cumulo-reel.core/ReelOp :merge
                            true $ match (parse-wire-op-doc doc items tag)
                              (:err msg) (Result :err msg)
                              (:ok op)
                                Result :ok $ cumulo-reel.core/ReelOp :domain op
          :schema $ quote $ Fn String
            -> $ Result (cumulo-reel.core/ReelOp WireOp) String
        'parse-router-state $ %{} 'CodeEntry (:doc "|Decode RouterState from ws-edn map payload")
          :code $ quote $ defn parse-router-state (doc idx)
            let
                rname $ match (cirru/map-get-tag doc idx |name)
                  (:none) :home
                  (:some ni)
                    match (cirru/node-at doc ni)
                      (:tag t) (route-str->tag t)
                      _ :home
                rdata? $ match (cirru/map-get-tag doc idx |data)
                  (:none) (Result :ok None)
                  (:some di)
                    match (cirru/node-at doc di)
                      (:nil) (Result :ok None)
                      (:string s)
                        Result :ok $ Some s
                      _ $ Result :ok None
                rtitle? $ match (cirru/map-get-tag doc idx |title)
                  (:none) (Result :ok None)
                  (:some ti) (cirru/as-opt-string doc ti)
              match rdata?
                (:err msg) (Result :err msg)
                (:ok rd)
                  match rtitle?
                    (:err msg) (Result :err msg)
                    (:ok rt)
                      Result :ok $ cr/RouterState :name rname :data rd :title rt
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/RouterState String
        'parse-timedrop-draft $ %{} 'CodeEntry (:doc "|Decode TimedropDraft from ws-edn map payload")
          :code $ quote $ defn parse-timedrop-draft (doc idx)
            let
                time? $ match (cirru/map-get-tag doc idx |time)
                  (:none) (Result :err "|Timedrop missing :time")
                  (:some ti) (cirru/as-number doc ti)
                text? $ match (cirru/map-get-tag doc idx |text)
                  (:none) (Result :ok |)
                  (:some txi)
                    match (cirru/as-opt-string doc txi)
                      (:err msg) (Result :err msg)
                      (:ok opt)
                        Result :ok $ .unwrap-or opt |
              match time?
                (:err msg) (Result :err msg)
                (:ok ts)
                  match text?
                    (:err msg) (Result :err msg)
                    (:ok txt)
                      Result :ok $ TimedropDraft :time ts :text txt
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result TimedropDraft String
        'parse-timedrop-record $ %{} 'CodeEntry
          :doc "|Decode persisted TimedropRecord from timedrops.cirru"
          :code $ quote $ defn parse-timedrop-record (doc fallback-id idx)
            let
                tid $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    match (cirru/as-opt-string doc i)
                      (:ok opt) opt
                      (:err _) None
                  (:none) None
                ts? $ match (cirru/map-get-tag doc idx |time)
                  (:some i) (cirru/as-number doc i)
                  (:none) (Result :err "|Timedrop missing :time")
                txt? $ match (cirru/map-get-tag doc idx |text)
                  (:some i)
                    match (cirru/as-opt-string doc i)
                      (:err msg) (Result :err msg)
                      (:ok opt)
                        Result :ok $ .unwrap-or opt |
                  (:none) (Result :ok |)
              match ts?
                (:err msg) (Result :err msg)
                (:ok ts)
                  match txt?
                    (:err msg) (Result :err msg)
                    (:ok txt)
                      Result :ok $ TimedropRecord :id (.unwrap-or tid fallback-id) :time ts :text txt
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result TimedropRecord String
        'parse-timedrops-loop $ %{} 'CodeEntry
          :doc "|Decode Map String TimedropRecord from timedrops.cirru"
          :code $ quote $ defn parse-timedrops-loop (doc pairs idx len acc)
            if (&>= idx len) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-timedrop-record doc k $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok td)
                        recur doc pairs (&+ idx 1) len $ assoc acc k td
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String TimedropRecord)
            -> $ Result (Map String TimedropRecord) String
        'parse-user-record $ %{} 'CodeEntry
          :doc "|Decode persisted UserRecord from timedrops.cirru"
          :code $ quote $ defn parse-user-record (doc fallback-id idx)
            let
                uid $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    match (cirru/as-opt-string doc i)
                      (:ok opt) opt
                      (:err _) None
                  (:none) None
                name? $ match (cirru/map-get-tag doc idx |name)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :name")
                nick $ match (cirru/map-get-tag doc idx |nickname)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) None
                  (:none) None
                avatar? $ match (cirru/map-get-tag doc idx |avatar)
                  (:some i) (cirru/as-opt-string doc i)
                  (:none) (Result :ok None)
                pwd? $ match (cirru/map-get-tag doc idx |password)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :password")
              match name?
                (:err msg) (Result :err msg)
                (:ok uname)
                  match pwd?
                    (:err msg) (Result :err msg)
                    (:ok pwd)
                      match avatar?
                        (:err msg) (Result :err msg)
                        (:ok av)
                          Result :ok $ cr/UserRecord :id (.unwrap-or uid fallback-id) :name uname :nickname nick :avatar av :password pwd
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result cr/UserRecord String
        'parse-users-loop $ %{} 'CodeEntry
          :doc "|Decode Map String UserRecord entries from timedrops.cirru"
          :code $ quote $ defn parse-users-loop (doc pairs idx len acc)
            if (&>= idx len) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-user-record doc k $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok u)
                        recur doc pairs (&+ idx 1) len $ assoc acc k u
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String cr/UserRecord)
            -> $ Result (Map String cr/UserRecord) String
        'parse-wire-op-doc $ %{} 'CodeEntry (:doc "|Decode parsed wire tuple into closed WireOp")
          :code $ quote $ defn parse-wire-op-doc (doc items tag)
            if
              &< (&list:count items) 2
              cond
                  &= tag |user/log-out
                  Result :ok $ WireOp :user/log-out
                true $ Result :err "|Wire operation tuple requires tag and payload"
              let
                  payload-idx $ &list:nth items 1
                cond
                    &= tag |user/log-in
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/log-in (:username creds) (:password creds)
                  (&= tag |user/sign-up)
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/sign-up (:username creds) (:password creds)
                  (&= tag |user/log-out)
                    Result :ok $ WireOp :user/log-out
                  (&= tag |router/change)
                    match (parse-router-state doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok r)
                        Result :ok $ WireOp :router/change r
                  (&= tag |timedrop/create-one)
                    match (parse-timedrop-draft doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok draft)
                        Result :ok $ WireOp :timedrop/create-one draft
                  (&= tag |timedrop/remove-one)
                    match (cirru/as-string doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok tid)
                        Result :ok $ WireOp :timedrop/remove-one tid
                  (&= tag |session/remove-message)
                    match (cirru/node-at doc payload-idx)
                      (:string s)
                        Result :ok $ WireOp :session/remove-message s
                      (:map _)
                        match (cirru/map-get-tag doc payload-idx |id)
                          (:none) (Result :err "|session/remove-message missing :id")
                          (:some i)
                            match (cirru/as-string doc i)
                              (:err msg) (Result :err msg)
                              (:ok mid)
                                Result :ok $ WireOp :session/remove-message mid
                      _ $ Result :err "|Expected string or map with :id for :session/remove-message"
                  true $ Result :err $ &str:concat "|Unknown Timedrops wire operation: " tag
          :schema $ quote $ Fn cirru/EdnDoc (List Number) String
            -> $ Result WireOp String
        'project-client-twig $ %{} 'CodeEntry
          :doc "|Project closed TwigVal view for a session matching app.twig.container/twig-container"
          :code $ quote $ defn project-client-twig (db sess reel-length now-ms)
            let
                user? $ match (:user-id sess)
                  (:none) None
                  (:some uid)
                    &map:get (:users db) uid
                logged-in? $ .some? user?
                color $ std-pure/hex-color-from-seed $ &+ now-ms (&* reel-length 65793)
                sess-count $ &map:count $ :sessions db
                user-val $ match user?
                  (:none) (edn-diff/TwigVal :nil)
                  (:some user) (cr/twig-user-view user)
                route $ :router sess
                sess-route-str $ route-tag->str $ :name route
                router-val $ match user?
                  (:none) (edn-diff/TwigVal :nil)
                  (:some _user)
                    let
                        rname $ :name route
                        tds-val $ if (&= rname :home)
                          twig-timedrop-map $ :timedrops db
                          edn-diff/TwigVal :map $ []
                        members-val $ if (&= rname :profile)
                          cr/twig-profile-map $ cr/project-members (:sessions db) (:users db)
                          edn-diff/TwigVal :map $ []
                      edn-diff/TwigVal :map $ []
                        edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str rname
                        edn-diff/twig-entry-tag |timedrops tds-val
                        edn-diff/twig-entry-tag |members members-val
              edn-diff/TwigVal :map $ []
                edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool logged-in?
                edn-diff/twig-entry-tag |session $ cr/twig-session sess sess-route-str
                edn-diff/twig-entry-tag |reel-length $ edn-diff/TwigVal :number reel-length
                edn-diff/twig-entry-tag |user user-val
                edn-diff/twig-entry-tag |router router-val
                edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number sess-count
                edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string color
          :schema $ quote $ Fn TimedropsDb cr/SessionRecord Number Number (-> edn-diff/TwigVal)
        'reel-op-mutates-storage? $ %{} 'CodeEntry
          :doc "|Check whether applying ReelOp updates persisted storage fields"
          :code $ quote $ defn reel-op-mutates-storage? (db op sid)
            match op
              (:reset) false
              (:merge) false
              (:domain domain-op)
                match domain-op
                  (:user/sign-up username _)
                    .none? $ cr/find-user-by-name (:users db) username
                  (:timedrop/create-one _) true
                  (:timedrop/remove-one tid)
                    .some? $ &map:get (:timedrops db) tid
                  _ false
          :schema $ quote $ Fn TimedropsDb (cumulo-reel.core/ReelOp WireOp) Number (-> Bool)
        'route-str->tag $ %{} 'CodeEntry
          :doc "|Map known route tag names without runtime tag interning"
          :code $ quote $ defn route-str->tag (name)
            cond
                &= name |home
                , :home
              (&= name |profile) :profile
              true :home
          :schema $ quote $ Fn String (-> Tag)
        'route-tag->str $ %{} 'CodeEntry (:doc "|Format known route Tag without reflection")
          :code $ quote $ defn route-tag->str (t)
            cond
                &= t :home
                , |home
              (&= t :profile) |profile
              true |home
          :schema $ quote $ Fn Tag (-> String)
        'twig-timedrop $ %{} 'CodeEntry (:doc "|Encode TimedropRecord into TwigVal")
          :code $ quote $ defn twig-timedrop (t)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id t
              edn-diff/twig-entry-tag |time $ edn-diff/TwigVal :number $ :time t
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text t
          :schema $ quote $ Fn TimedropRecord (-> edn-diff/TwigVal)
        'twig-timedrop-map $ %{} 'CodeEntry (:doc "|Encode Map String TimedropRecord into TwigVal")
          :code $ quote $ defn twig-timedrop-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k t)
                append acc $ edn-diff/twig-entry-str k $ twig-timedrop t
          :schema $ quote $ Fn (Map String TimedropRecord) (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry
        :doc "|Closed-type WASI domain model and TwigVal projection for Timedrops"
        :code $ quote $ ns app.wasi-model
          :require (calcit.std.cirru-edn :as cirru) (calcit.std.pure :as std-pure) (cumulo-reel.realtime :as cr) (recollect.edn-diff :as edn-diff)
    'app.wasi.config $ %{} 'FileEntry
      :defs $ {}
        'AppConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct AppConfig (:unionid-token String) (:jwt-secret Buffer) (:session-key Buffer) (:cookie-name String)
            :invite-code $ Option String
            :dev-mode Bool
          :schema $ quote StructDef
        'build-app-config $ %{} 'CodeEntry
          :code $ quote $ defn build-app-config (app-env unionid-tok jwt-sec session-key-raw invite-code)
            fn-type $ Fn (Option String) (Option String) (Option String) (Option String) (Option String)
              -> $ Result AppConfig String
            let
                dev? $ dev-env? app-env
              match (resolve-secret unionid-tok dev? |timedrops-dev-unionid-token-2026 |UNIONID_AUTH_TOKEN)
                (:err msg) (Result :err msg)
                (:ok resolved-unid)
                  match (resolve-secret jwt-sec dev? |timedrops-dev-jwt-hs256-secret-key-2026! |APP_JWT_SECRET)
                    (:err msg) (Result :err msg)
                    (:ok resolved-jwt-str)
                      let
                          jwt-buf $ .to-utf8-bytes resolved-jwt-str
                        if
                          < (.len jwt-buf) 32
                          Result :err "|APP_JWT_SECRET must be at least 32 UTF-8 bytes for HS256"
                          match
                            resolve-secret session-key-raw dev? |0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef |APP_SESSION_KEY
                            (:err msg) (Result :err msg)
                            (:ok resolved-session-raw)
                              match (parse-session-key resolved-session-raw)
                                (:err msg) (Result :err msg)
                                (:ok session-buf)
                                  Result :ok $ AppConfig :unionid-token resolved-unid :jwt-secret jwt-buf :session-key session-buf :cookie-name |timedrops_session :invite-code (non-empty-opt invite-code) :dev-mode dev?
          :schema $ quote $ Fn (Option String) (Option String) (Option String) (Option String) (Option String)
            -> $ Result AppConfig String
          :tests $ [] $ %{} 'TestEntry (:name |config-fail-closed-and-key-formats)
            :code $ quote $ do
              assert= true $ .err? $ app.wasi.config/build-app-config None None None None None
              assert= true $ .err? $ app.wasi.config/build-app-config (Some |dev) None None (Some |short-key) None
              match
                app.wasi.config/build-app-config (Some |dev) None None None None
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= true $ :dev-mode cfg
                    assert= |timedrops_session $ :cookie-name cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= None $ :invite-code cfg
              match
                app.wasi.config/build-app-config (Some |prod) (Some |unid-tok) (Some |0123456789abcdef0123456789abcdef) (Some |0123456789abcdef0123456789abcdef) (Some |secret-invite)
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= false $ :dev-mode cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= (Some |secret-invite) (:invite-code cfg)
            :tags $ #{} :pure
        'dev-env? $ %{} 'CodeEntry
          :code $ quote $ defn dev-env? (env-opt)
            fn-type $ Fn (Option String) (-> Bool)
            match env-opt
              (:none) false
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  or (= trimmed |dev)
                    or (= trimmed |development) (= trimmed |local)
          :schema $ quote $ Fn (Option String) (-> Bool)
        'load-app-config $ %{} 'CodeEntry
          :code $ quote $ defn load-app-config ()
            fn-type $ Fn
              -> $ Result AppConfig String
              :features :env :io
            let
                session-key-env $ match
                  non-empty-opt $ get-env |APP_SESSION_KEY
                  (:some v) (Some v)
                  (:none) (get-env |APP_COOKIE_KEY_HEX)
              build-app-config (get-env |APP_ENV) (get-env |UNIONID_AUTH_TOKEN) (get-env |APP_JWT_SECRET) session-key-env $ get-env |APP_INVITE_CODE
          :schema $ quote $ Fn
            -> $ Result AppConfig String
            :features :env :io
        'non-empty-opt $ %{} 'CodeEntry
          :code $ quote $ defn non-empty-opt (opt)
            fn-type $ Fn (Option String)
              -> $ Option String
            match opt
              (:none) None
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  if (.empty? trimmed) None $ Some trimmed
          :schema $ quote $ Fn (Option String)
            -> $ Option String
        'parse-session-key $ %{} 'CodeEntry
          :code $ quote $ defn parse-session-key (raw)
            fn-type $ Fn String $ -> (Result Buffer String)
            if
              = (.len raw) 64
              match (hex->buffer raw)
                (:ok buf)
                  if
                    = (.len buf) 32
                    Result :ok buf
                    Result :err "|APP_SESSION_KEY decoded hex length must be 32 bytes"
                (:err _)
                  Result :err "|APP_SESSION_KEY (64 chars) is not valid hexadecimal"
              let
                  raw-buf $ .to-utf8-bytes raw
                if
                  = (.len raw-buf) 32
                  Result :ok raw-buf
                  Result :err "|APP_SESSION_KEY must be 64 hex characters or 32 UTF-8 bytes"
          :schema $ quote $ Fn String
            -> $ Result Buffer String
        'resolve-secret $ %{} 'CodeEntry
          :code $ quote $ defn resolve-secret (opt dev? dev-fallback env-name)
            fn-type $ Fn (Option String) Bool String String $ -> (Result String String)
            match (non-empty-opt opt)
              (:some val) (Result :ok val)
              (:none)
                if dev? (Result :ok dev-fallback)
                  Result :err $ str "|missing required secret environment variable " env-name "| (set APP_ENV=dev to allow local development defaults)"
          :schema $ quote $ Fn (Option String) Bool String String
            -> $ Result String String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.config $ :require
          calcit.web.auth :refer $ hex->buffer
    'app.wasi.db $ %{} 'FileEntry
      :defs $ {}
        'db-create-drop $ %{} 'CodeEntry
          :code $ quote $ defn db-create-drop (backend req-id owner text dropped-at-ms)
            fn-type $ Fn UnidBackend String String String Number
              -> $ Result DropRecord UnidError
              :features :io
            let?
                did $ db-next-id-from-query backend (str req-id |-next-did) "|from drops\naggregate { max_id = max id }"
              let
                  d $ DropRecord :id did :owner-username owner :text text :dropped-at-ms dropped-at-ms
                  q $ with-params
                    query-request (str req-id |-ins-drop) "|insert drops $row\nreturning"
                    {} $ |row $ encode-drop-row d
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert drops returned no rows"
                    (:some row)
                      match (decode-drop-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
          :schema $ quote $ Fn UnidBackend String String String Number
            -> $ Result DropRecord UnidError
            :features :io
        'db-delete-drop $ %{} 'CodeEntry
          :code $ quote $ defn db-delete-drop (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result Bool UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-del-drop) "|delete drops\nfilter id == $id && owner_username == $owner\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                Result :ok $ >
                  .len $ :rows resp
                  , 0
          :schema $ quote $ Fn UnidBackend String Number String
            -> $ Result Bool UnidError
            :features :io
        'db-find-user-by-username $ %{} 'CodeEntry
          :code $ quote $ defn db-find-user-by-username (backend req-id username)
            fn-type $ Fn UnidBackend String String
              -> $ Result (Option UserRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-find-user) "|from users\nfilter username == $username\ntake 1"
                  {} $ |username $ unid-text username
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-user-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok u)
                        Result :ok $ Some u
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result (Option UserRecord) UnidError
            :features :io
        'db-health $ %{} 'CodeEntry
          :code $ quote $ defn db-health (backend)
            fn-type $ Fn UnidBackend
              -> $ Result HealthStatus UnidError
              :features :io
            health-backend backend
          :schema $ quote $ Fn UnidBackend
            -> $ Result HealthStatus UnidError
            :features :io
        'db-insert-user $ %{} 'CodeEntry
          :code $ quote $ defn db-insert-user (backend req-id username nickname password-hash now-ms)
            fn-type $ Fn UnidBackend String String String String Number
              -> $ Result UserRecord UnidError
              :features :io
            let?
                uid $ db-next-id-from-query backend (str req-id |-next-uid) "|from users\naggregate { max_id = max id }"
              let
                  user $ UserRecord :id uid :username username :nickname nickname :password-hash password-hash :created-at-ms now-ms
                  q $ with-params
                    query-request (str req-id |-ins-user) "|insert users $user\nreturning"
                    {} $ |user $ encode-user-row user
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert users returned no rows"
                    (:some row)
                      match (decode-user-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved-user) (Result :ok saved-user)
          :schema $ quote $ Fn UnidBackend String String String String Number
            -> $ Result UserRecord UnidError
            :features :io
        'db-list-drops $ %{} 'CodeEntry
          :code $ quote $ defn db-list-drops (backend req-id owner)
            fn-type $ Fn UnidBackend String String
              -> $ Result (List DropRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-list-drops) "|from drops\nfilter owner_username == $owner\nsort -dropped_at_ms"
                  {} $ |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                decode-drop-rows-loop (:rows resp) 0
                  .len $ :rows resp
                  []
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result (List DropRecord) UnidError
            :features :io
        'db-next-id-from-query $ %{} 'CodeEntry
          :code $ quote $ defn db-next-id-from-query (backend req-id query-src)
            fn-type $ Fn UnidBackend String String
              -> $ Result Number UnidError
              :features :io
            let
                q $ query-request req-id query-src
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok 1)
                  (:some row)
                    match (decode-opt-int-col row |max_id)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok max-opt)
                        match max-opt
                          (:none) (Result :ok 1)
                          (:some max-val)
                            Result :ok $ + max-val 1
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result Number UnidError
            :features :io
        'db-update-drop $ %{} 'CodeEntry
          :code $ quote $ defn db-update-drop (backend req-id id owner text)
            fn-type $ Fn UnidBackend String Number String String
              -> $ Result (Option DropRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-upd-drop) "|update drops\nfilter id == $id && owner_username == $owner\nset text = $text\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
                    |text $ unid-text text
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-drop-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok saved)
                        Result :ok $ Some saved
          :schema $ quote $ Fn UnidBackend String Number String String
            -> $ Result (Option DropRecord) UnidError
            :features :io
        'decode-drop-rows-loop $ %{} 'CodeEntry
          :code $ quote $ defn decode-drop-rows-loop (rows idx n acc)
            fn-type $ Fn
              List $ Map String UnidValue
              , Number Number (List DropRecord)
                -> $ Result (List DropRecord) UnidError
            if (>= idx n) (Result :ok acc)
              match (.get rows idx)
                (:none) (Result :ok acc)
                (:some row)
                  match (decode-drop-row row)
                    (:err msg)
                      Result :err $ decode-err msg
                    (:ok d)
                      recur rows (+ idx 1) n $ .append acc d
          :schema $ quote $ Fn
            List $ Map String UnidValue
            , Number Number (List DropRecord)
              -> $ Result (List DropRecord) UnidError
        'decode-err $ %{} 'CodeEntry
          :code $ quote $ defn decode-err (msg)
            fn-type $ Fn String $ -> UnidError
            unid-error |E_DECODE msg
          :schema $ quote $ Fn String (-> UnidError)
        'timedrops-wasi-backend $ %{} 'CodeEntry
          :code $ quote $ defn timedrops-wasi-backend (cfg)
            fn-type $ Fn AppConfig $ -> UnidBackend
            wasi-backend $ with-bearer-token (default-client-config) (:unionid-token cfg)
          :schema $ quote $ Fn AppConfig (-> UnidBackend)
        'unid-error->api-error $ %{} 'CodeEntry
          :code $ quote $ defn unid-error->api-error (err req-id)
            fn-type $ Fn UnidError String $ -> ApiError
            let
                code $ :code err
                msg $ :message err
                base $ cond
                    or (= code |E_UNIQUE) (= code |E_CONFLICT)
                    conflict-error msg
                  (or (= code |E_VALIDATION) (= code |E_SYNTAX))
                    bad-request msg
                  true $ bad-gateway $ str "|database error (" code "|): " msg
              with-error-request-id base req-id
          :schema $ quote $ Fn UnidError String (-> ApiError)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.db $ :require
          app.wasi.config :refer $ AppConfig
          app.wasi.domain :refer $ DropRecord UserRecord conflict-error decode-drop-row decode-opt-int-col decode-user-row encode-drop-row encode-user-row
          calcit.web.http :refer $ ApiError bad-gateway bad-request with-error-request-id
          unionid.client :refer $ UnidBackend execute-backend health-backend wasi-backend
          unionid.protocol :refer $ HealthStatus UnidError query-request unid-error with-params
          unionid.wasi :refer $ default-client-config with-bearer-token
          unionid.wire :refer $ UnidValue unid-int unid-text
    'app.wasi.domain $ %{} 'FileEntry
      :defs $ {}
        'AuthUser $ %{} 'CodeEntry
          :code $ quote $ defstruct AuthUser (:id Number) (:username String) (:nickname String)
          :schema $ quote StructDef
        'DropRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct DropRecord (:id Number) (:owner-username String) (:text String) (:dropped-at-ms Number)
          :schema $ quote StructDef
        'HealthInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct HealthInfo (:ok Bool) (:service String) (:db-ok Bool) (:read-only Bool)
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct UserRecord (:id Number) (:username String) (:nickname String) (:password-hash String) (:created-at-ms Number)
          :schema $ quote StructDef
        'conflict-error $ %{} 'CodeEntry
          :code $ quote $ defn conflict-error (msg)
            fn-type $ Fn String $ -> ApiError
            ApiError :status (assert-type 409 UInt16) :code |CONFLICT :message msg :request-id None
          :schema $ quote $ Fn String (-> ApiError)
        'decode-drop-row $ %{} 'CodeEntry
          :code $ quote $ defn decode-drop-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result DropRecord String
            let?
                id $ row-safe-int row |id
                owner $ row-text row |owner_username
                text $ row-text row |text
                dropped-at-ms $ row-safe-int row |dropped_at_ms
              Result :ok $ DropRecord :id id :owner-username owner :text text :dropped-at-ms dropped-at-ms
          :schema $ quote $ Fn (Map String UnidValue)
            -> $ Result DropRecord String
        'decode-opt-int-col $ %{} 'CodeEntry
          :code $ quote $ defn decode-opt-int-col (row col)
            fn-type $ Fn (Map String UnidValue) String $ ->
              Result (Option Number) String
            match (row-option row col)
              (:err msg) (Result :err msg)
              (:ok opt-val)
                match opt-val
                  (:none) (Result :ok None)
                  (:some inner)
                    let
                        tmp $ {} $ |v inner
                      match (row-safe-int tmp |v)
                        (:err msg) (Result :err msg)
                        (:ok n)
                          Result :ok $ Some n
          :schema $ quote $ Fn (Map String UnidValue) String
            -> $ Result (Option Number) String
        'decode-user-row $ %{} 'CodeEntry
          :code $ quote $ defn decode-user-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result UserRecord String
            let?
                id $ row-safe-int row |id
                username $ row-text row |username
                nickname $ row-text row |nickname
                phc $ row-text row |password_hash
                created-at-ms $ row-safe-int row |created_at_ms
              Result :ok $ UserRecord :id id :username username :nickname nickname :password-hash phc :created-at-ms created-at-ms
          :schema $ quote $ Fn (Map String UnidValue)
            -> $ Result UserRecord String
        'drop->json $ %{} 'CodeEntry
          :code $ quote $ defn drop->json (d)
            fn-type $ Fn DropRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id d
              |owner_username $ JsonValue :string $ :owner-username d
              |text $ JsonValue :string $ :text d
              |dropped_at_ms $ JsonValue :number $ :dropped-at-ms d
          :schema $ quote $ Fn DropRecord (-> JsonValue)
        'encode-drop-row $ %{} 'CodeEntry
          :code $ quote $ defn encode-drop-row (d)
            fn-type $ Fn DropRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id d
              |owner_username $ unid-text $ :owner-username d
              |text $ unid-text $ :text d
              |dropped_at_ms $ unid-int $ :dropped-at-ms d
          :schema $ quote $ Fn DropRecord (-> UnidValue)
        'encode-user-row $ %{} 'CodeEntry
          :code $ quote $ defn encode-user-row (u)
            fn-type $ Fn UserRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id u
              |username $ unid-text $ :username u
              |nickname $ unid-text $ :nickname u
              |password_hash $ unid-text $ :password-hash u
              |created_at_ms $ unid-int $ :created-at-ms u
          :schema $ quote $ Fn UserRecord (-> UnidValue)
        'expect-json-object $ %{} 'CodeEntry
          :code $ quote $ defn expect-json-object (doc)
            fn-type $ Fn JsonValue $ ->
              Result (Map String JsonValue) String
            match doc
              (:object obj) (Result :ok obj)
              _ $ Result :err "|expected JSON object"
          :schema $ quote $ Fn JsonValue
            -> $ Result (Map String JsonValue) String
        'has-whitespace-loop $ %{} 'CodeEntry
          :code $ quote $ defn has-whitespace-loop (s i n)
            fn-type $ Fn String Number Number $ -> Bool
            if (>= i n) false $ match (.get s i)
              (:none) false
              (:some ch)
                if
                  or (= ch "| ")
                    or (= ch "|\t")
                      or (= ch "|\n") (= ch "|")
                  , true $ recur s (+ i 1) n
          :schema $ quote $ Fn String Number Number (-> Bool)
        'json->auth-user $ %{} 'CodeEntry
          :code $ quote $ defn json->auth-user (doc)
            fn-type $ Fn JsonValue $ -> (Result AuthUser String)
            let?
                obj $ expect-json-object doc
                id $ json-req-int obj |id
                username $ json-req-string obj |username
                nickname $ json-req-string obj |nickname
              Result :ok $ AuthUser :id id :username username :nickname nickname
          :schema $ quote $ Fn JsonValue
            -> $ Result AuthUser String
        'json->drop $ %{} 'CodeEntry
          :code $ quote $ defn json->drop (doc)
            fn-type $ Fn JsonValue $ -> (Result DropRecord String)
            let?
                obj $ expect-json-object doc
                id $ json-req-int obj |id
                owner $ json-req-string obj |owner_username
                text $ json-req-string obj |text
                dropped-at-ms $ json-req-int obj |dropped_at_ms
              Result :ok $ DropRecord :id id :owner-username owner :text text :dropped-at-ms dropped-at-ms
          :schema $ quote $ Fn JsonValue
            -> $ Result DropRecord String
        'json->drops-loop $ %{} 'CodeEntry
          :code $ quote $ defn json->drops-loop (items idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List DropRecord)
              -> $ Result (List DropRecord) String
            if (>= idx n) (Result :ok acc)
              match (.get items idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->drop item)
                    (:err msg) (Result :err msg)
                    (:ok d)
                      recur items (+ idx 1) n $ .append acc d
          :schema $ quote $ Fn (List JsonValue) Number Number (List DropRecord)
            -> $ Result (List DropRecord) String
        'json->health-info $ %{} 'CodeEntry
          :code $ quote $ defn json->health-info (doc)
            fn-type $ Fn JsonValue $ -> (Result HealthInfo String)
            let?
                obj $ expect-json-object doc
                ok? $ json-req-bool obj |ok
                svc $ json-req-string obj |service
                db-obj $ json-req-object obj |db
                db-ok $ json-req-bool db-obj |ok
                ro $ json-req-bool db-obj |read_only
              Result :ok $ HealthInfo :ok ok? :service svc :db-ok db-ok :read-only ro
          :schema $ quote $ Fn JsonValue
            -> $ Result HealthInfo String
        'json-req-array $ %{} 'CodeEntry
          :code $ quote $ defn json-req-array (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (List JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:array items) (Result :ok items)
                  _ $ Result :err $ str "|field " k "| must be an array"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (List JsonValue) String
        'json-req-bool $ %{} 'CodeEntry
          :code $ quote $ defn json-req-bool (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Bool String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:bool b) (Result :ok b)
                  _ $ Result :err $ str "|field " k "| must be a boolean"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result Bool String
        'json-req-int $ %{} 'CodeEntry
          :code $ quote $ defn json-req-int (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Number String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:number n) (Result :ok n)
                  _ $ Result :err $ str "|field " k "| must be an integer"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result Number String
        'json-req-object $ %{} 'CodeEntry
          :code $ quote $ defn json-req-object (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Map String JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:object inner) (Result :ok inner)
                  _ $ Result :err $ str "|field " k "| must be an object"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (Map String JsonValue) String
        'json-req-string $ %{} 'CodeEntry
          :code $ quote $ defn json-req-string (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result String String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:string s) (Result :ok s)
                  _ $ Result :err $ str "|field " k "| must be a string"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result String String
        'normalize-username $ %{} 'CodeEntry
          :code $ quote $ defn normalize-username (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
                n $ .len trimmed
              cond
                  < n 2
                  Result :err "|username must be at least 2 characters"
                (> n 32) (Result :err "|username must be at most 32 characters")
                (has-whitespace-loop trimmed 0 n) (Result :err "|username cannot contain whitespace")
                true $ Result :ok trimmed
          :schema $ quote $ Fn String
            -> $ Result String String
        'user->public-json $ %{} 'CodeEntry
          :code $ quote $ defn user->public-json (u)
            fn-type $ Fn UserRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id u
              |username $ JsonValue :string $ :username u
              |nickname $ JsonValue :string $ :nickname u
          :schema $ quote $ Fn UserRecord (-> JsonValue)
        'validate-drop-text $ %{} 'CodeEntry
          :code $ quote $ defn validate-drop-text (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
              if
                > (.len trimmed) 2000
                Result :err "|drop text must be at most 2000 characters"
                Result :ok trimmed
          :schema $ quote $ Fn String
            -> $ Result String String
        'validate-password $ %{} 'CodeEntry
          :code $ quote $ defn validate-password (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                n $ .len raw
              cond
                  < n 8
                  Result :err "|password must be at least 8 characters"
                (> n 128) (Result :err "|password must be at most 128 characters")
                true $ Result :ok raw
          :schema $ quote $ Fn String
            -> $ Result String String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.domain $ :require
          calcit.web.http :refer $ ApiError
          unionid.wire :refer $ UnidValue row-option row-safe-int row-text unid-int unid-record unid-text
    'app.wasi.http $ %{} 'FileEntry
      :defs $ {}
        'app-middlewares $ %{} 'CodeEntry
          :code $ quote $ defn app-middlewares ()
            fn-type $ Fn
              -> $ List $ Fn WebContext
                Fn WebContext (-> HttpResponse) (:features :io)
                -> HttpResponse
                :features :io
              :features :io
            let
                cors-cfg $ CorsConfig :allowed-origins ([] |http://127.0.0.1:8080 |http://localhost:8080 |http://127.0.0.1:3000 |http://localhost:3000) :allowed-methods ([] |GET |POST |PUT |DELETE |OPTIONS) :allowed-headers ([] |Authorization |Content-Type |X-Request-Id) :exposed-headers ([] |X-Request-Id |ETag) :allow-credentials true :max-age-seconds 600
              [] (cors-middleware cors-cfg) security-headers-middleware
          :schema $ quote $ Fn
            -> $ List $ Fn WebContext
              Fn WebContext (-> HttpResponse) (:features :io)
              -> HttpResponse
              :features :io
            :features :io
        'app-routes $ %{} 'CodeEntry
          :code $ quote $ defn app-routes (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ -> (List Route)
            let
                auth-mw $ bearer-or-cookie-auth-middleware (:jwt-secret cfg) (:session-key cfg) (:cookie-name cfg)
                public-routes $ []
                  Route :method (HttpMethod :get) :pattern |/health :handler $ make-health-handler backend
                  calcit.web.router/client-error-route
                  Route :method (HttpMethod :post) :pattern |/api/auth/register :handler $ make-register-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/login :handler $ make-login-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/logout :handler $ make-logout-handler cfg
                  Route :method (HttpMethod :post) :pattern |/api/auth/qr-exchange :handler $ make-qr-exchange-handler cfg backend
                authed-routes $ wrap-routes ([] auth-mw)
                  []
                    Route :method (HttpMethod :get) :pattern |/api/auth/me :handler $ make-me-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/auth/qr-token :handler $ make-qr-token-handler cfg
                    Route :method (HttpMethod :get) :pattern |/api/drops :handler $ make-list-drops-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/drops :handler $ make-create-drop-handler backend
                    Route :method (HttpMethod :put) :pattern |/api/drops/:id :handler $ make-update-drop-handler backend
                    Route :method (HttpMethod :delete) :pattern |/api/drops/:id :handler $ make-delete-drop-handler backend
              .concat public-routes authed-routes
          :schema $ quote $ Fn AppConfig UnidBackend
            -> $ List Route
          :tests $ []
            %{} 'TestEntry (:name |argon2id-and-invite-code-gate)
              :code $ quote $ do
                match (calcit.web.auth/hash-password |super-secret-pass-2026)
                  (:err msg) (raise msg)
                  (:ok phc)
                    do
                      assert= (Result :ok true) (calcit.web.auth/verify-password |super-secret-pass-2026 phc)
                      assert= (Result :ok false) (calcit.web.auth/verify-password |wrong-password phc)
                let
                    cfg-no-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                    cfg-with-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |INVITE-2026)
                    alice-row $ {}
                      |id $ unionid.wire/unid-int 1
                      |username $ unionid.wire/unid-text |alice
                      |nickname $ unionid.wire/unid-text |Alice
                      |password_hash $ unionid.wire/unid-text |phc
                      |created_at_ms $ unionid.wire/unid-int 1700000000000
                    store $ -> (unionid.mock/empty-mock-store)
                      unionid.mock/with-mock-rows "|from users\naggregate { max_id = max id }" ([]) ([])
                      unionid.mock/with-mock-rows "|insert users $user\nreturning" ([]) ([] alice-row)
                    backend $ unionid.client/mock-backend store
                    reg-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |INVITE-2026
                        |nickname $ JsonValue :string |Alice
                    bad-invite-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |WRONG-CODE
                    mk-req $ fn (body-str)
                      fn-type $ Fn String $ -> HttpRequest
                      HttpRequest :method (HttpMethod :post) :path |/api/auth/register :headers
                        [] $ calcit.web.http/make-header |content-type |application/json
                        , :body $ HttpBody :text body-str
                    resp-closed $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-no-invite backend (mk-req reg-body)
                    resp-wrong $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req bad-invite-body)
                    resp-ok $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req reg-body)
                  assert= (assert-type 403 UInt16) (:status resp-closed)
                  assert= (assert-type 403 UInt16) (:status resp-wrong)
                  assert= (assert-type 201 UInt16) (:status resp-ok)
              :tags $ #{} :io
            %{} 'TestEntry (:name |strict-two-user-data-isolation)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |DROP-KEY)
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-bob
                  alice-drop-row $ {}
                    |id $ unionid.wire/unid-int 10
                    |owner_username $ unionid.wire/unid-text |alice
                    |text $ unionid.wire/unid-text |alice-private-drop
                    |dropped_at_ms $ unionid.wire/unid-int now-ms
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from drops\nfilter owner_username == $owner\nsort -dropped_at_ms" ([]) ([] alice-drop-row)
                  bob-empty-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from drops\nfilter owner_username == $owner\nsort -dropped_at_ms" ([]) ([])
                    unionid.mock/with-mock-rows "|update drops\nfilter id == $id && owner_username == $owner\nset text = $text\nreturning" ([]) ([])
                    unionid.mock/with-mock-rows "|delete drops\nfilter id == $id && owner_username == $owner\nreturning" ([]) ([])
                  run-req! $ fn (store method path tok body-opt)
                    fn-type $ Fn unionid.mock/UnidMockStore HttpMethod String String (Option String) (-> HttpResponse) (:features :io)
                    let
                        hdrs $ [] (calcit.web.http/make-header |content-type |application/json)
                          calcit.web.http/make-header |authorization $ str "|Bearer " tok
                        body $ match body-opt
                          (:none) (HttpBody :empty)
                          (:some s) (HttpBody :text s)
                        req $ HttpRequest :method method :path path :headers hdrs :body body
                      .unwrap $ app.wasi.http/handle-request-with-backend cfg (unionid.client/mock-backend store) req
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  a-drops-resp $ run-req! alice-store (HttpMethod :get) |/api/drops tok-a None
                  a-drops-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text a-drops-resp
                  a-drops-arr $ .unwrap $ app.wasi.domain/json-req-array a-drops-obj |drops
                  b-drops-resp $ run-req! bob-empty-store (HttpMethod :get) |/api/drops tok-b None
                  b-drops-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text b-drops-resp
                  b-drops-arr $ .unwrap $ app.wasi.domain/json-req-array b-drops-obj |drops
                  b-put-a-drop $ run-req! bob-empty-store (HttpMethod :put) |/api/drops/10 tok-b $ Some
                    .to-json $ JsonValue :object $ {}
                      |text $ JsonValue :string |hijacked
                  b-del-a-drop $ run-req! bob-empty-store (HttpMethod :delete) |/api/drops/10 tok-b None
                assert= (assert-type 200 UInt16) (:status a-drops-resp)
                assert= 1 $ .len a-drops-arr
                assert= (assert-type 200 UInt16) (:status b-drops-resp)
                assert= 0 $ .len b-drops-arr
                assert= (assert-type 404 UInt16) (:status b-put-a-drop)
                assert= (assert-type 404 UInt16) (:status b-del-a-drop)
              :tags $ #{} :io
            %{} 'TestEntry (:name |qr-login-issue-exchange-and-invalid-token)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-qr
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  alice-row $ {}
                    |id $ unionid.wire/unid-int 1
                    |username $ unionid.wire/unid-text |alice
                    |nickname $ unionid.wire/unid-text |Alice
                    |password_hash $ unionid.wire/unid-text |phc
                    |created_at_ms $ unionid.wire/unid-int 1700000000000
                  store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from users\nfilter username == $username\ntake 1" ([]) ([] alice-row)
                  backend $ unionid.client/mock-backend store
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  unauth-qr-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers ([]) :body $ HttpBody :empty
                  unauth-qr-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend unauth-qr-req
                  issue-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers
                    [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok-a
                    , :body $ HttpBody :empty
                  issue-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend issue-req
                  issue-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text issue-resp
                  qr-tok $ .unwrap $ calcit.web.http/json-req-str issue-obj |token
                  exchange-body $ .to-json $ JsonValue :object
                    {} $ |token $ JsonValue :string qr-tok
                  exchange-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text exchange-body
                  exchange-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend exchange-req
                  exchange-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text exchange-resp
                  exchanged-jwt $ .unwrap $ calcit.web.http/json-req-str exchange-obj |token
                  bad-body $ .to-json $ JsonValue :object
                    {} $ |token $ JsonValue :string |invalid.qr-token
                  bad-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text bad-body
                  bad-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend bad-req
                assert= (assert-type 401 UInt16) (:status unauth-qr-resp)
                assert= (assert-type 200 UInt16) (:status issue-resp)
                assert= false $ .empty? qr-tok
                assert= (assert-type 200 UInt16) (:status exchange-resp)
                assert= false $ .empty? exchanged-jwt
                assert= (assert-type 401 UInt16) (:status bad-resp)
              :tags $ #{} :io
        'handle-request $ %{} 'CodeEntry
          :code $ quote $ defn handle-request (req)
            fn-type $ Fn HttpRequest
              -> $ Result HttpResponse String
              :features :env :io
            match (load-app-config)
              (:err msg)
                Result :ok $ error-response $ internal-error msg
              (:ok cfg)
                handle-request-with-backend cfg (timedrops-wasi-backend cfg) req
          :schema $ quote $ Fn HttpRequest
            -> $ Result HttpResponse String
            :features :env :io
        'handle-request-with-backend $ %{} 'CodeEntry
          :code $ quote $ defn handle-request-with-backend (cfg backend req)
            fn-type $ Fn AppConfig UnidBackend HttpRequest
              -> $ Result HttpResponse String
              :features :io
            serve-http (app-middlewares) (app-routes cfg backend) req
          :schema $ quote $ Fn AppConfig UnidBackend HttpRequest
            -> $ Result HttpResponse String
            :features :io
        'issue-auth-response $ %{} 'CodeEntry
          :code $ quote $ defn issue-auth-response (cfg ctx status user)
            fn-type $ Fn AppConfig WebContext UInt16 UserRecord
              -> $ Result HttpResponse ApiError
              :features :io
            let
                now-ms $ now-epoch-ms
                principal $ AuthPrincipal :subject (:username user) :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 2592000000) :session-id $ :request-id ctx
              let?
                  jwt $ map-err->api-error
                    sign-jwt-hs256 (:jwt-secret cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|JWT signing error: " msg
                  sealed-sid $ map-err->api-error
                    seal-session (:session-key cfg) (:cookie-name cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|session seal error: " msg
                let
                    cookie-hdr $ set-cookie-header (:cookie-name cfg) sealed-sid $ session-cookie-spec cfg
                    payload $ JsonValue :object $ {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string jwt
                      |user $ user->public-json user
                  Result :ok $ with-header (json-response status payload) (:name cookie-hdr) (:value cookie-hdr)
          :schema $ quote $ Fn AppConfig WebContext UInt16 UserRecord
            -> $ Result HttpResponse ApiError
            :features :io
        'make-create-drop-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-create-drop-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 32768
                  obj $ require-json-object doc
                  raw-text $ json-opt-str obj |text |
                  text $ or-bad-request $ validate-drop-text raw-text
                  dropped-at-ms $ json-opt-int obj |dropped_at_ms $ now-epoch-ms
                  saved $ unid-res (:request-id ctx)
                    db-create-drop backend (:request-id ctx) (:subject principal) text dropped-at-ms
                Result :ok $ created-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |drop $ drop->json saved
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-delete-drop-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-delete-drop-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  did $ or-bad-request $ parse-route-id ctx
                  deleted? $ unid-res (:request-id ctx)
                    db-delete-drop backend (:request-id ctx) did $ :subject principal
                if deleted?
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |deleted_id $ JsonValue :number did
                  Result :err $ not-found "|drop not found"
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-health-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-health-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  st $ unid-res (:request-id ctx) (db-health backend)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool $ :ok st
                    |service $ JsonValue :string |timedrops
                    |db $ JsonValue :object $ {}
                      |ok $ JsonValue :bool $ :ok st
                      |read_only $ JsonValue :bool $ :read-only st
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-list-drops-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-list-drops-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  drops $ unid-res (:request-id ctx)
                    db-list-drops backend (:request-id ctx) (:subject principal)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |drops $ JsonValue :array $ .map drops drop->json
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-login-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-login-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  password $ json-req-str obj |password
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) username
                  user $ option-or-err user-opt $ unauthorized "|invalid username or password"
                  valid? $ map-err->api-error
                    verify-password password $ :password-hash user
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|password verification error: " msg
                  _ $ if valid? (Result :ok &unit)
                    Result :err $ unauthorized "|invalid username or password"
                issue-auth-response cfg ctx (assert-type 200 UInt16) user
          :schema $ quote $ Fn AppConfig UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-logout-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-logout-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            fn (ctx)
              fn-type $ Fn WebContext (-> HttpResponse) (:features :io)
              let
                  clr-hdr $ clear-cookie-header (:cookie-name cfg) (session-cookie-spec cfg)
                  body $ JsonValue :object $ {}
                    |ok $ JsonValue :bool true
                    |request_id $ JsonValue :string $ :request-id ctx
                with-header (ok-json body) (:name clr-hdr) (:value clr-hdr)
          :schema $ quote $ Fn AppConfig
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-me-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-me-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) (:subject principal)
                  user $ option-or-err user-opt $ unauthorized "|user not found"
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |user $ user->public-json user
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-qr-exchange-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-exchange-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  now-ms $ now-epoch-ms
                let?
                    doc $ read-json-body (:request ctx) 16384
                    obj $ require-json-object doc
                    token $ json-req-str obj |token
                    username $ map-err->api-error
                      verify-qr-login-token (:session-key cfg) token now-ms
                      fn (_msg)
                        fn-type $ Fn String $ -> ApiError
                        unauthorized "|invalid or expired QR login token"
                    user-opt $ unid-res (:request-id ctx)
                      db-find-user-by-username backend (:request-id ctx) username
                    user $ option-or-err user-opt $ unauthorized "|user not found"
                  issue-auth-response cfg ctx (assert-type 200 UInt16) user
        'make-qr-token-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-token-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  now-ms $ now-epoch-ms
                  ttl-ms 120000
                let?
                    token $ map-err->api-error
                      issue-qr-login-token (:session-key cfg) (:subject principal) now-ms ttl-ms
                      fn (msg)
                        fn-type $ Fn String $ -> ApiError
                        internal-error $ str "|QR login token error: " msg
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string token
                      |expires_in $ JsonValue :number 120
                      |expires_at_ms $ JsonValue :number $ + now-ms ttl-ms
        'make-register-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-register-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  expected-invite $ option-or-err (:invite-code cfg)
                    forbidden "|registration is closed: APP_INVITE_CODE is not configured"
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  provided-invite $ map-err->api-error (json-req-str obj |invite_code)
                    fn (_)
                      fn-type $ Fn ApiError $ -> ApiError
                      forbidden "|invite_code is required"
                  _ $ if (verify-shared-secret expected-invite provided-invite) (Result :ok &unit)
                    Result :err $ forbidden "|invalid invite_code"
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  raw-password $ json-req-str obj |password
                  password $ or-bad-request $ validate-password raw-password
                  raw-nick-str $ json-opt-str obj |nickname |
                let
                    raw-nick $ .trim raw-nick-str "| "
                    nickname $ if (.empty? raw-nick) username raw-nick
                  let?
                      phc $ map-err->api-error (hash-password password)
                        fn (msg)
                          fn-type $ Fn String $ -> ApiError
                          internal-error $ str "|Argon2id error: " msg
                      saved-user $ unid-res (:request-id ctx)
                        db-insert-user backend (:request-id ctx) username nickname phc $ now-epoch-ms
                    issue-auth-response cfg ctx (assert-type 201 UInt16) saved-user
          :schema $ quote $ Fn AppConfig UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-update-drop-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-update-drop-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  did $ or-bad-request $ parse-route-id ctx
                  doc $ read-json-body (:request ctx) 32768
                  obj $ require-json-object doc
                  raw-text $ json-req-str obj |text
                  text $ or-bad-request $ validate-drop-text raw-text
                  drop-opt $ unid-res (:request-id ctx)
                    db-update-drop backend (:request-id ctx) did (:subject principal) text
                  saved $ or-not-found drop-opt "|drop not found"
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |drop $ drop->json saved
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'now-epoch-ms $ %{} 'CodeEntry
          :code $ quote $ defn now-epoch-ms ()
            fn-type $ Fn (-> Number) (:features :io)
            floor $ unix-time-ms
          :schema $ quote $ Fn (-> Number) (:features :io)
        'parse-route-id $ %{} 'CodeEntry
          :code $ quote $ defn parse-route-id (ctx)
            fn-type $ Fn WebContext $ -> (Result Number String)
            match (route-param ctx |id)
              (:none) (Result :err "|missing ':id' route parameter")
              (:some raw-id)
                match (parse-strict-int raw-id)
                  (:err msg)
                    Result :err $ str "|invalid id: " msg
                  (:ok n)
                    if (< n 1) (Result :err "|id must be a positive integer") (Result :ok n)
          :schema $ quote $ Fn WebContext
            -> $ Result Number String
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            fn-type $ Fn $ -> Unit
            , &unit
          :schema $ quote $ Fn (-> Unit)
        'session-cookie-spec $ %{} 'CodeEntry
          :code $ quote $ defn session-cookie-spec (cfg)
            fn-type $ Fn AppConfig $ -> CookieSpec
            CookieSpec :path |/ :max-age (Some 2592000) :http-only true :secure
              not $ :dev-mode cfg
              , :same-site $ SameSite :lax
          :schema $ quote $ Fn AppConfig (-> CookieSpec)
        'unid-res $ %{} 'CodeEntry
          :code $ quote $ defn unid-res (req-id res)
            map-err->api-error res $ fn (err)
              fn-type $ Fn UnidError $ -> ApiError
              unid-error->api-error err req-id
          :schema $ quote $ Fn String (Result T UnidError)
            -> $ Result T ApiError
            :generics T
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.http $ :require
          app.wasi.config :refer $ AppConfig load-app-config
          app.wasi.db :refer $ db-create-drop db-delete-drop db-find-user-by-username db-health db-insert-user db-list-drops db-update-drop timedrops-wasi-backend unid-error->api-error
          app.wasi.domain :refer $ UserRecord drop->json normalize-username user->public-json validate-drop-text validate-password
          calcit.web.auth :refer $ AuthPrincipal hash-password issue-qr-login-token seal-session sign-jwt-hs256 verify-password verify-qr-login-token verify-shared-secret
          calcit.web.http :refer $ ApiError CookieSpec SameSite clear-cookie-header created-json error-response forbidden internal-error json-opt-int json-opt-str json-req-str json-response map-err->api-error not-found ok-json option-or-err or-bad-request or-not-found parse-strict-int read-json-body require-json-object set-cookie-header unauthorized with-header
          calcit.web.router :refer $ CorsConfig Route WebContext authed-handler bearer-or-cookie-auth-middleware cors-middleware result-handler route-param security-headers-middleware serve-http wrap-routes
          unionid.client :refer $ UnidBackend
          unionid.protocol :refer $ UnidError
    'app.wasi.web $ %{} 'FileEntry
      :defs $ {}
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store initial-store
          :schema $ quote $ Ref AppStore
        'bootstrap-session! $ %{} 'CodeEntry
          :code $ quote $ defn bootstrap-session! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            load-health!
            fetch-me! $ fn (res)
              fn-type $ Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg)
                  do
                    reset! *store $ -> @*store (assoc :bootstrapping? false)
                      assoc :error-msg $ Some msg
                    render-app!
                (:ok user-opt)
                  match user-opt
                    (:none)
                      do
                        reset! *store $ -> @*store (assoc :bootstrapping? false) (assoc :user None)
                        render-app!
                    (:some user) (on-authenticated! user None)
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            fn-type $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
            match op
              (:submit-auth) (handle-submit-auth!)
              (:logout) (handle-logout!)
              (:submit-drop) (handle-submit-drop!)
              (:save-edit-drop) (handle-save-edit-drop!)
              (:delete-drop id) (handle-delete-drop! id)
              (:refresh-all) (load-user-data!)
              _ $ do
                reset! *store $ apply-draft-op @*store op
                render-app!
          :schema $ quote $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
        'handle-delete-drop! $ %{} 'CodeEntry
          :code $ quote $ defn handle-delete-drop! (id)
            fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
            render-app!
            delete-drop! id $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> @*store (assoc :busy? false) (assoc :editing-drop-id None) (assoc :editing-text-draft |)
                      assoc :notice-msg $ Some "|已删除记录"
                    render-app!
                    load-user-data!
          :schema $ quote $ Fn Number (-> Unit) (:features :io :js-ffi :state)
        'handle-logout! $ %{} 'CodeEntry
          :code $ quote $ defn handle-logout! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ assoc @*store :busy? true
            render-app!
            submit-logout! $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> initial-store (assoc :bootstrapping? false)
                      assoc :health $ :health @*store
                      assoc :notice-msg $ Some "|已安全退出登录"
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-save-edit-drop! $ %{} 'CodeEntry
          :code $ quote $ defn handle-save-edit-drop! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
              match (:editing-drop-id s)
                (:none) &unit
                (:some id)
                  do
                    reset! *store $ -> s (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
                    render-app!
                    update-drop! id (:editing-text-draft s)
                      fn (res)
                        fn-type $ Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
                        match res
                          (:err msg) (set-error! msg)
                          (:ok _)
                            do
                              reset! *store $ -> @*store (assoc :busy? false) (assoc :editing-drop-id None) (assoc :editing-text-draft |)
                                assoc :notice-msg $ Some "|已更新备注"
                              render-app!
                              load-user-data!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-submit-auth! $ %{} 'CodeEntry
          :code $ quote $ defn handle-submit-auth! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
              reset! *store $ -> s (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
              render-app!
              submit-auth! (:auth-mode s) (:username-draft s) (:password-draft s) (:invite-code-draft s) (:nickname-draft s)
                fn (res)
                  fn-type $ Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
                  match res
                    (:err msg) (set-error! msg)
                    (:ok user)
                      on-authenticated! user $ Some "|欢迎回来"
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-submit-drop! $ %{} 'CodeEntry
          :code $ quote $ defn handle-submit-drop! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
              reset! *store $ -> s (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
              render-app!
              create-drop! (:note-draft s)
                fn (res)
                  fn-type $ Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
                  match res
                    (:err msg) (set-error! msg)
                    (:ok _)
                      do
                        reset! *store $ -> @*store (assoc :busy? false) (assoc :note-draft |)
                          assoc :notice-msg $ Some "|已记录此刻"
                        render-app!
                        load-user-data!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'load-health! $ %{} 'CodeEntry
          :code $ quote $ defn load-health! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-health! $ fn (res)
              fn-type $ Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err _) &unit
                (:ok h)
                  do
                    reset! *store $ assoc @*store :health $ Some h
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'load-user-data! $ %{} 'CodeEntry
          :code $ quote $ defn load-user-data! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-drops! $ fn (res)
              fn-type $ Fn
                Result (List DropRecord) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg) (set-error! msg)
                (:ok drops)
                  do
                    reset! *store $ -> @*store (assoc :drops drops) (assoc :busy? false)
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-app!
            bootstrap-session!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            fn-type $ Fn (-> DomElement) (:features :js-ffi)
            .unwrap $ query-selector |#app
          :schema $ quote $ Fn (-> DomElement) (:features :js-ffi)
        'on-authenticated! $ %{} 'CodeEntry
          :code $ quote $ defn on-authenticated! (user notice)
            fn-type $ Fn AuthUser (Option String) (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :bootstrapping? false) (assoc :busy? false)
              assoc :user $ Some user
              assoc :password-draft |
              assoc :invite-code-draft |
              assoc :error-msg None
              assoc :notice-msg notice
            render-app!
            load-user-data!
          :schema $ quote $ Fn AuthUser (Option String) (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            clear-cache!
            render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-with! (mount-target)
              fn () $ comp-app @*store
              , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'set-error! $ %{} 'CodeEntry
          :code $ quote $ defn set-error! (msg)
            fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? false)
              assoc :error-msg $ Some msg
              assoc :notice-msg None
            render-app!
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web $ :require
          app.wasi.domain :refer $ AuthUser DropRecord HealthInfo
          app.wasi.web-api :refer $ create-drop! delete-drop! fetch-drops! fetch-health! fetch-me! submit-auth! submit-logout! update-drop!
          app.wasi.web-types :refer $ AppStore WebOp apply-draft-op initial-store
          app.wasi.web-ui :refer $ comp-app
          respo.core :refer $ clear-cache! render-with!
          respo.dom :refer $ DomElement
          respo.ffi.browser :refer $ query-selector
    'app.wasi.web-api $ %{} 'FileEntry
      :defs $ {}
        'create-drop! $ %{} 'CodeEntry
          :code $ quote $ defn create-drop! (text on-done!)
            fn-type $ Fn String
              Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |text $ JsonValue :string text
              ajax/post-json! |/api/drops payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |drop)
                        (:none) (Result :err "|missing drop in response")
                        (:some d-doc) (json->drop d-doc)
          :schema $ quote $ Fn String
            Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'delete-drop! $ %{} 'CodeEntry
          :code $ quote $ defn delete-drop! (id on-done!)
            fn-type $ Fn Number
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/delete-json! (str |/api/drops/ id)
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
          :schema $ quote $ Fn Number
            Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'fetch-drops! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-drops! (on-done!)
            fn-type $ Fn
              Fn
                Result (List DropRecord) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/drops $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                      arr $ json-req-array obj |drops
                    json->drops-loop arr 0 (.len arr) ([])
          :schema $ quote $ Fn
            Fn
              Result (List DropRecord) String
              -> Unit
              :features :io :js-ffi :state
            -> Unit
            :features :io :js-ffi :state
        'fetch-health! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-health! (on-done!)
            fn-type $ Fn
              Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/health $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc) (json->health-info doc)
          :schema $ quote $ Fn
            Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'fetch-me! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-me! (on-done!)
            fn-type $ Fn
              Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/auth/me $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  if
                    = (:status err) 401
                    Result :ok None
                    Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                    match (.get obj |user)
                      (:none) (Result :err "|missing user in /api/auth/me")
                      (:some u-doc)
                        let?
                            u $ json->auth-user u-doc
                          Result :ok $ Some u
          :schema $ quote $ Fn
            Fn
              Result (Option AuthUser) String
              -> Unit
              :features :io :js-ffi :state
            -> Unit
            :features :io :js-ffi :state
        'submit-auth! $ %{} 'CodeEntry
          :code $ quote $ defn submit-auth! (mode username password invite-code nickname on-done!)
            fn-type $ Fn AuthMode String String String String
              Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                url $ match mode
                  (:login) |/api/auth/login
                  (:register) |/api/auth/register
                payload $ match mode
                  (:login)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                  (:register)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                      |invite_code $ JsonValue :string invite-code
                      |nickname $ JsonValue :string nickname
              ajax/post-json! url payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |user)
                        (:none) (Result :err "|missing user in auth response")
                        (:some u-doc) (json->auth-user u-doc)
          :schema $ quote $ Fn AuthMode String String String String
            Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'submit-logout! $ %{} 'CodeEntry
          :code $ quote $ defn submit-logout! (on-done!)
            fn-type $ Fn
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/post-json! |/api/auth/logout
              JsonValue :object $ {}
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
          :schema $ quote $ Fn
            Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'update-drop! $ %{} 'CodeEntry
          :code $ quote $ defn update-drop! (id text on-done!)
            fn-type $ Fn Number String
              Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |text $ JsonValue :string text
              ajax/put-json! (str |/api/drops/ id) payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |drop)
                        (:none) (Result :err "|missing drop in response")
                        (:some d-doc) (json->drop d-doc)
          :schema $ quote $ Fn Number String
            Fn (Result DropRecord String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-api $ :require (js-ffi.ajax :as ajax)
          app.wasi.domain :refer $ AuthUser DropRecord HealthInfo expect-json-object json->auth-user json->drop json->drops-loop json->health-info json-req-array
          app.wasi.web-types :refer $ AuthMode
    'app.wasi.web-types $ %{} 'FileEntry
      :defs $ {}
        'AppStore $ %{} 'CodeEntry
          :code $ quote $ defstruct AppStore (:bootstrapping? Bool) (:busy? Bool)
            :user $ Option AuthUser
            :health $ Option HealthInfo
            :auth-mode AuthMode
            :username-draft String
            :password-draft String
            :invite-code-draft String
            :nickname-draft String
            :active-tab TabKind
            :drops $ List DropRecord
            :note-draft String
            :editing-drop-id $ Option Number
            :editing-text-draft String
            :error-msg $ Option String
            :notice-msg $ Option String
          :schema $ quote StructDef
        'AuthMode $ %{} 'CodeEntry
          :code $ quote $ defenum AuthMode (:login) (:register)
          :schema $ quote EnumDef
        'TabKind $ %{} 'CodeEntry
          :code $ quote $ defenum TabKind (:drops) (:account)
          :schema $ quote EnumDef
        'WebOp $ %{} 'CodeEntry
          :code $ quote $ defenum WebOp (:set-auth-mode AuthMode) (:set-username String) (:set-password String) (:set-invite-code String) (:set-nickname String) (:submit-auth) (:logout) (:set-tab TabKind) (:set-note-draft String) (:submit-drop) (:start-edit-drop DropRecord) (:set-editing-text String) (:cancel-edit-drop) (:save-edit-drop) (:delete-drop Number) (:refresh-all) (:clear-banners)
          :schema $ quote EnumDef
        'apply-draft-op $ %{} 'CodeEntry
          :code $ quote $ defn apply-draft-op (store op)
            fn-type $ Fn AppStore WebOp $ -> AppStore
            match op
              (:set-auth-mode mode)
                -> store (assoc :auth-mode mode) (assoc :error-msg None) (assoc :notice-msg None)
              (:set-username v) (assoc store :username-draft v)
              (:set-password v) (assoc store :password-draft v)
              (:set-invite-code v) (assoc store :invite-code-draft v)
              (:set-nickname v) (assoc store :nickname-draft v)
              (:set-tab tab)
                -> store (assoc :active-tab tab) (assoc :error-msg None)
              (:set-note-draft v) (assoc store :note-draft v)
              (:start-edit-drop d)
                -> store
                  assoc :editing-drop-id $ Some $ :id d
                  assoc :editing-text-draft $ :text d
                  assoc :error-msg None
              (:set-editing-text v) (assoc store :editing-text-draft v)
              (:cancel-edit-drop)
                -> store (assoc :editing-drop-id None) (assoc :editing-text-draft |)
              (:clear-banners)
                -> store (assoc :error-msg None) (assoc :notice-msg None)
              _ store
          :schema $ quote $ Fn AppStore WebOp (-> AppStore)
        'initial-store $ %{} 'CodeEntry
          :code $ quote $ def initial-store
            AppStore :bootstrapping? true :busy? false :user None :health None :auth-mode (AuthMode :login) :username-draft | :password-draft | :invite-code-draft | :nickname-draft | :active-tab (TabKind :drops) :drops ([]) :note-draft | :editing-drop-id None :editing-text-draft | :error-msg None :notice-msg None
          :schema $ quote AppStore
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-types $ :require
          app.wasi.domain :refer $ AuthUser DropRecord HealthInfo
    'app.wasi.web-ui $ %{} 'FileEntry
      :defs $ {}
        'QrLoginWindow $ %{} 'CodeEntry
          :code $ quote $ deftrait QrLoginWindow
            .show-qr-login! $ Fn QrLoginWindow (-> Unit) (:features :io :js-ffi)
            .scan-qr-login! $ Fn QrLoginWindow (-> Unit) (:features :io :js-ffi)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:scan-qr-login! |__topixScanQrLogin) (:show-qr-login! |__topixShowQrLogin)
          :schema $ quote Trait
        'build-drop-cards-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-drop-cards-loop (store drops idx n acc)
            fn-type $ Fn AppStore (List DropRecord) Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get drops idx)
              (:none) acc
              (:some d)
                let
                    prev-ms-opt $ match
                      .get drops $ + idx 1
                      (:none) None
                      (:some prev-d)
                        Some $ :dropped-at-ms prev-d
                    editing? $ match (:editing-drop-id store)
                      (:none) false
                      (:some eid)
                        = eid $ :id d
                    card $ comp-drop-card store d prev-ms-opt editing?
                  recur store drops (+ idx 1) n $ .append acc $ keyed-element
                    str |drop- $ :id d
                    , card
          :schema $ quote $ Fn AppStore (List DropRecord) Number Number (List ChildPair)
            -> $ List ChildPair
        'comp-account-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-account-tab (store user)
            fn-type $ Fn AppStore AuthUser $ -> Element
            let
                health-label $ match (:health store)
                  (:none) "|检查中..."
                  (:some h)
                    if
                      and (:ok h) (:db-ok h)
                      , "|在线 · Unionid 正常" "|状态异常"
              div
                {} $ :class-name |card
                div $ {} (:class-name |card-title) (:inner-text "|账号与服务")
                div
                  {} $ :class-name |field
                  span $ {} (:class-name |card-sub) (:inner-text "|用户名")
                  span $ {}
                    :inner-text $ :username user
                    :style $ {} (:font-weight |700) (:font-size |16px)
                div
                  {} $ :class-name |field
                  span $ {} (:class-name |card-sub) (:inner-text "|昵称")
                  span $ {}
                    :inner-text $ :nickname user
                    :style $ {} (:font-weight |600) (:font-size |15px)
                div
                  {} $ :class-name |field
                  span $ {} (:class-name |card-sub) (:inner-text "|服务状态")
                  span $ {} (:inner-text health-label)
                    :style $ {} (:font-weight |600) (:font-size |14px)
                div
                  {} $ :class-name |row-wrap
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|刷新数据"
                    :on-click $ on-op $ WebOp :refresh-all
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|手机扫码登录"
                    :on-click $ fn (_e _d!)
                      fn-type $ Fn RespoEvent
                        Fn WebOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .show-qr-login! $ qr-login-window
                  button $ {} (:class-name "|btn btn-danger")
                    :disabled $ :busy? store
                    :inner-text "|退出登录"
                    :on-click $ on-op $ WebOp :logout
          :schema $ quote $ Fn AppStore AuthUser (-> Element)
        'comp-app $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-app (store)
            div
              {} $ :class-name |app-shell
              comp-topbar store
              comp-banners store
              if (:bootstrapping? store)
                div $ {} (:class-name "|card empty-state") (:inner-text "|正在恢复会话...")
                match (:user store)
                  (:none) (comp-auth-panel store)
                  (:some user)
                    div
                      {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |14px)
                      match (:active-tab store)
                        (:drops) (comp-drops-tab store)
                        (:account) (comp-account-tab store user)
                      comp-mobile-tabbar store
          :schema $ quote $ Fn AppStore (-> Component) (:features :js-ffi)
        'comp-auth-panel $ %{} 'CodeEntry
          :code $ quote $ defn comp-auth-panel (store)
            fn-type $ Fn AppStore $ -> Element
            let
                is-reg? $ match (:auth-mode store)
                  (:register) true
                  (:login) false
              div
                {} $ :class-name |auth-wrap
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |auth-hero
                    span $ {} $ :class-name |auth-logo
                    div $ {} (:class-name |card-title) (:inner-text |Timedrops)
                    div $ {} (:class-name |card-sub) (:inner-text "|一键记录此刻，清晰回看每段间隔")
                  div
                    {} $ :class-name |segmented
                    button $ {}
                      :class-name $ if is-reg? |seg-btn "|seg-btn seg-btn-active"
                      :inner-text "|登录"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :login)
                    button $ {}
                      :class-name $ if is-reg? "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|邀请码注册"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :register)
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|用户名")
                    input $ {} (:class-name |input) (:placeholder "|2~32位字符，不含空格")
                      :value $ :username-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-username $ read-event-value e
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|密码")
                    input $ {} (:class-name |input) (:type |password) (:placeholder "|至少 8 位密码")
                      :value $ :password-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-password $ read-event-value e
                  if is-reg?
                    div
                      {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |12px)
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|邀请码")
                        input $ {} (:class-name |input) (:placeholder "|请输入邀请码")
                          :value $ :invite-code-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-invite-code $ read-event-value e
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|昵称（可选）")
                        input $ {} (:class-name |input) (:placeholder "|展示昵称，默认同用户名")
                          :value $ :nickname-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-nickname $ read-event-value e
                    span $ {}
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :busy? store
                    :inner-text $ if (:busy? store) "|处理中..." $ if is-reg? "|创建账号" "|登录"
                    :on-click $ on-op $ WebOp :submit-auth
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|扫码登录"
                    :on-click $ fn (_e _d!)
                      fn-type $ Fn RespoEvent
                        Fn WebOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .scan-qr-login! $ qr-login-window
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-banners $ %{} 'CodeEntry
          :code $ quote $ defn comp-banners (store)
            fn-type $ Fn AppStore $ -> Element
            match (:error-msg store)
              (:some msg)
                div
                  {} $ :class-name "|banner banner-err"
                  span $ {} $ :inner-text msg
                  button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                    :on-click $ on-op $ WebOp :clear-banners
              (:none)
                match (:notice-msg store)
                  (:some msg)
                    div
                      {} $ :class-name "|banner banner-ok"
                      span $ {} $ :inner-text msg
                      button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                        :on-click $ on-op $ WebOp :clear-banners
                  (:none)
                    span $ {}
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-drop-card $ %{} 'CodeEntry
          :code $ quote $ defn comp-drop-card (store d prev-ms-opt editing?)
            fn-type $ Fn AppStore DropRecord (Option Number) Bool $ -> Element
            let
                gap-badge $ match prev-ms-opt
                  (:none)
                    span $ {} (:class-name |drop-gap) (:inner-text "|起点")
                  (:some prev-ms)
                    span $ {} (:class-name |drop-gap)
                      :inner-text $ str "|间隔 " $ format-duration-ms
                        - (:dropped-at-ms d) prev-ms
              div
                {} $ :class-name |drop-card
                div
                  {} $ :class-name |row-between
                  div
                    {} $ :class-name |row-wrap
                    span $ {} (:class-name |drop-time)
                      :inner-text $ format-time-ms $ :dropped-at-ms d
                    , gap-badge
                  div
                    {} $ :class-name |row-wrap
                    if editing?
                      span $ {}
                      button $ {} (:class-name "|btn btn-sm")
                        :disabled $ :busy? store
                        :inner-text "|编辑"
                        :on-click $ on-op $ WebOp :start-edit-drop d
                    button $ {} (:class-name "|btn btn-sm btn-danger")
                      :disabled $ :busy? store
                      :inner-text "|删除"
                      :on-click $ on-op $ WebOp :delete-drop (:id d)
                if editing?
                  div
                    {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |10px)
                    input $ {} (:class-name |input) (:placeholder "|修改备注内容...")
                      :value $ :editing-text-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-editing-text $ read-event-value e
                    div
                      {} $ :class-name |row-wrap
                      button $ {} (:class-name "|btn btn-sm btn-primary")
                        :disabled $ :busy? store
                        :inner-text "|保存"
                        :on-click $ on-op $ WebOp :save-edit-drop
                      button $ {} (:class-name "|btn btn-sm")
                        :disabled $ :busy? store
                        :inner-text "|取消"
                        :on-click $ on-op $ WebOp :cancel-edit-drop
                  if
                    .empty? $ :text d
                    div $ {} (:class-name |drop-text-empty) (:inner-text "|（无备注，仅记录时间点）")
                    div $ {} (:class-name |drop-text)
                      :inner-text $ :text d
          :schema $ quote $ Fn AppStore DropRecord (Option Number) Bool (-> Element)
        'comp-drops-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-drops-tab (store)
            fn-type $ Fn AppStore $ -> Element
            let
                drops $ :drops store
                total-count $ .len drops
                today-count $ count-today-drops drops
                cards $ build-drop-cards-loop store drops 0 total-count $ []
              div
                {} $ :class-name |split-desktop
                div
                  {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |16px)
                  div
                    {} $ :class-name |card
                    div $ {} (:class-name |card-title) (:inner-text "|记录此刻")
                    div $ {} (:class-name |card-sub) (:inner-text "|点一下立即落下时间点滴，可顺手写一句备注")
                    div
                      {} $ :class-name |field
                      textarea $ {} (:class-name |drop-textarea) (:placeholder "|此刻在做什么、刚完成什么？（可选）")
                        :value $ :note-draft store
                        :on-input $ fn (e d!)
                          fn-type $ Fn RespoEvent
                            Fn WebOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :js-ffi :state
                          d! $ WebOp :set-note-draft $ read-event-value e
                    button $ {} (:class-name "|btn btn-primary btn-drop-now")
                      :disabled $ :busy? store
                      :inner-text $ if (:busy? store) "|记录中..." "|Drop now · 记录此刻"
                      :on-click $ on-op $ WebOp :submit-drop
                  div
                    {} $ :class-name |card
                    div $ {} (:class-name |card-title) (:inner-text "|统计")
                    div
                      {} $ :class-name |kpi-row
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|今日记录")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str today-count
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|累计记录")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str total-count
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |row-between
                    div $ {} (:class-name |card-title) (:inner-text "|时间线")
                    button $ {} (:class-name "|btn btn-sm")
                      :disabled $ :busy? store
                      :inner-text "|刷新"
                      :on-click $ on-op $ WebOp :refresh-all
                  if (= total-count 0)
                    div $ {} (:class-name |empty-state) (:inner-text "|还没有时间点滴，点击左侧「记录此刻」落下一滴吧。")
                    keyed->
                      {} $ :class-name |drop-list
                      , cards
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-mobile-tabbar $ %{} 'CodeEntry
          :code $ quote $ defn comp-mobile-tabbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                active $ :active-tab store
                drops? $ tab-eq? active $ TabKind :drops
                account? $ tab-eq? active $ TabKind :account
              div
                {} $ :class-name |mobile-tabbar
                button
                  {}
                    :class-name $ if drops? "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :drops)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|⏱")
                  span $ {} $ :inner-text "|记录"
                button
                  {}
                    :class-name $ if account? "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :account)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|☺")
                  span $ {} $ :inner-text "|账号"
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-topbar $ %{} 'CodeEntry
          :code $ quote $ defn comp-topbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                active $ :active-tab store
                drops? $ tab-eq? active $ TabKind :drops
                account? $ tab-eq? active $ TabKind :account
              div
                {} $ :class-name |topbar
                div
                  {} $ :class-name |brand
                  span $ {} $ :class-name |brand-logo
                  div ({})
                    div $ {} (:class-name |brand-title) (:inner-text |Timedrops)
                    div $ {} (:class-name |brand-sub) (:inner-text "|此刻时间点滴")
                match (:user store)
                  (:none)
                    span $ {}
                  (:some user)
                    div
                      {} $ :class-name |desktop-nav
                      button $ {}
                        :class-name $ if drops? "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|记录"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :drops)
                      button $ {}
                        :class-name $ if account? "|nav-btn nav-btn-active" |nav-btn
                        :inner-text $ :nickname user
                        :on-click $ on-op $ WebOp :set-tab (TabKind :account)
          :schema $ quote $ Fn AppStore (-> Element)
        'count-day-loop $ %{} 'CodeEntry
          :code $ quote $ defn count-day-loop (drops idx n target-day acc)
            fn-type $ Fn (List DropRecord) Number Number Number Number $ -> Number
            if (>= idx n) acc $ match (.get drops idx)
              (:none) acc
              (:some d)
                let
                    next-acc $ if
                      =
                        day-index-cst $ :dropped-at-ms d
                        , target-day
                      + acc 1
                      , acc
                  recur drops (+ idx 1) n target-day next-acc
          :schema $ quote $ Fn (List DropRecord) Number Number Number Number (-> Number)
        'count-today-drops $ %{} 'CodeEntry
          :code $ quote $ defn count-today-drops (drops)
            fn-type $ Fn (List DropRecord) (-> Number)
            match (.first drops)
              (:none) 0
              (:some latest)
                let
                    latest-day $ day-index-cst $ :dropped-at-ms latest
                  count-day-loop drops 0 (.len drops) latest-day 0
          :schema $ quote $ Fn (List DropRecord) (-> Number)
        'day-index-cst $ %{} 'CodeEntry
          :code $ quote $ defn day-index-cst (ms)
            fn-type $ Fn Number $ -> Number
            floor $ /
              + ms $ * 8 3600000
              , 86400000
          :schema $ quote $ Fn Number (-> Number)
        'format-duration-ms $ %{} 'CodeEntry
          :code $ quote $ defn format-duration-ms (diff-ms)
            fn-type $ Fn Number $ -> String
            let
                safe-ms $ if (< diff-ms 0) 0 diff-ms
                total-sec $ floor $ / safe-ms 1000
                days $ floor $ / total-sec 86400
                rem-day $ - total-sec $ * days 86400
                hrs $ floor $ / rem-day 3600
                rem-hr $ - rem-day $ * hrs 3600
                mins $ floor $ / rem-hr 60
                secs $ - rem-hr $ * mins 60
              cond
                  > days 0
                  str days "|天" hrs "|小时"
                (> hrs 0) (str hrs "|小时" mins "|分")
                (> mins 0) (str mins "|分" secs "|秒")
                true $ str secs "|秒"
          :schema $ quote $ Fn Number (-> String)
        'format-time-ms $ %{} 'CodeEntry
          :code $ quote $ defn format-time-ms (ms)
            fn-type $ Fn Number $ -> String
            let
                total-sec $ floor $ /
                  + ms $ * 8 3600000
                  , 1000
                days-since-epoch $ floor $ / total-sec 86400
                sec-of-day $ - total-sec $ * days-since-epoch 86400
                hh $ floor $ / sec-of-day 3600
                rem-hr $ - sec-of-day $ * hh 3600
                mm $ floor $ / rem-hr 60
                ss $ - rem-hr $ * mm 60
                z $ + days-since-epoch 719468
                era $ floor $ /
                  if (>= z 0) z $ - z 146096
                  , 146097
                doe $ - z $ * era 146097
                yoe $ floor $ /
                  -
                    +
                      - doe $ floor $ / doe 1460
                      floor $ / doe 36524
                    floor $ / doe 146096
                  , 365
                y $ + yoe $ * era 400
                doy $ - doe $ -
                  + (* 365 yoe)
                    floor $ / yoe 4
                  floor $ / yoe 100
                mp $ floor $ /
                  + (* 5 doy) 2
                  , 153
                d $ +
                  - doy $ floor $ /
                    + (* 153 mp) 2
                    , 5
                  , 1
                mo $ if (< mp 10) (+ mp 3) (- mp 9)
                yr $ if (<= mo 2) (+ y 1) y
              str yr |- (pad2 mo) |- (pad2 d) "| " (pad2 hh) |: (pad2 mm) |: $ pad2 ss
          :schema $ quote $ Fn Number (-> String)
        'on-op $ %{} 'CodeEntry
          :code $ quote $ defn on-op (op)
            fn-type $ Fn WebOp $ ->
              Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
            fn (_e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
              d! op
          :schema $ quote $ Fn WebOp
            -> $ Fn RespoEvent
              Fn WebOp (-> Unit) (:features :io :state)
              -> Unit
              :features :io :state
        'pad2 $ %{} 'CodeEntry
          :code $ quote $ defn pad2 (n)
            fn-type $ Fn Number $ -> String
            if (< n 10) (str |0 n) (str n)
          :schema $ quote $ Fn Number (-> String)
        'qr-login-window $ %{} 'CodeEntry $ :code
          quote $ defn qr-login-window ()
            fn-type $ Fn (-> QrLoginWindow) (:features :js-ffi)
            js-cast js/window QrLoginWindow
        'read-event-value $ %{} 'CodeEntry
          :code $ quote $ defn read-event-value (e)
            fn-type $ Fn RespoEvent (-> String) (:features :js-ffi)
            let
                dom-ev $ :event e
              match
                js-nullish->option $ dom-ev :target
                (:none) |
                (:some target) (target :value)
          :schema $ quote $ Fn RespoEvent (-> String) (:features :js-ffi)
        'tab-eq? $ %{} 'CodeEntry
          :code $ quote $ defn tab-eq? (a b)
            fn-type $ Fn TabKind TabKind $ -> Bool
            = (tab-tag a) (tab-tag b)
          :schema $ quote $ Fn TabKind TabKind (-> Bool)
        'tab-tag $ %{} 'CodeEntry
          :code $ quote $ defn tab-tag (t)
            fn-type $ Fn TabKind $ -> Tag
            match t
              (:drops) :drops
              (:account) :account
          :schema $ quote $ Fn TabKind (-> Tag)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-ui $ :require
          app.wasi.domain :refer $ AuthUser DropRecord HealthInfo
          app.wasi.web-types :refer $ AppStore AuthMode TabKind WebOp
          respo.core :refer $ <> button defcomp div input keyed-> keyed-element span textarea
          respo.schema :refer $ ChildPair Component Element RespoEvent
