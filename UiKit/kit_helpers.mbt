/// - **Overlay**: builder-values — Pure-MoonBit headless accessible UI Kit parts (ARIA, state, keyboard, typeahead, virtual list) matching `opraying/effect-ui/UiKit` (`native + js`).

///|
/// Render a headless accessible button (`kit_button`).
pub fn[Props, Msg, R] kit_button(
  h : @Ui.ViewCtx[Props],
  on_press? : Msg,
  disabled~ : Bool = false,
  focusable_when_disabled~ : Bool = false,
  button_type~ : String = "button",
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let base = match element {
    Some(el) => el
    None => @UiHtml.html_button(h)
  }
  let b = base
    .attr("type", button_type)
    .attr("aria-disabled", if disabled { "true" } else { "false" })
    .bool_attr("disabled", disabled && !focusable_when_disabled)
  match (on_press, disabled) {
    (Some(msg), false) => b.on_click(msg)
    _ => b
  }
}

///|
/// Render a controlled headless input (`kit_input`).
pub fn[Props, Msg, R] kit_input(
  h : @Ui.ViewCtx[Props],
  value~ : String,
  on_update? : (String) -> Msg,
  disabled~ : Bool = false,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let base = match element {
    Some(el) => el
    None => @UiHtml.html_input(h)
  }
  let b = base.prop_str("value", value).bool_attr("disabled", disabled)
  match (on_update, disabled) {
    (Some(cb), false) => b.on_input(cb)
    _ => b
  }
}

///|
/// Headless parts handle for `kit_checkbox`.
pub struct CheckboxParts[Msg, R] {
  priv checked : Bool
  priv disabled : Bool
  priv on_toggle : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the checkbox root element with `role="checkbox"`, `aria-checked`, and toggle handler.
pub fn[Msg, R] CheckboxParts::root(
  self : CheckboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let next = !self.checked
  let b = el
    .attr("type", "button")
    .attr("role", "checkbox")
    .attr("aria-checked", if self.checked { "true" } else { "false" })
    .attr("data-state", if self.checked { "checked" } else { "unchecked" })
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_toggle)(next))
  }
}

///|
/// Decorate the checkbox visual indicator element.
pub fn[Msg, R] CheckboxParts::indicator(
  self : CheckboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("aria-hidden", "true")
  .attr("data-state", if self.checked { "checked" } else { "unchecked" })
}

///|
/// Render a headless accessible checkbox (`kit_checkbox`).
pub fn[Props, Msg, R] kit_checkbox(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CheckboxParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ checked, disabled, on_toggle, phantom: None, })
}

///|
/// Headless parts handle for `kit_switch`.
pub struct SwitchParts[Msg, R] {
  priv checked : Bool
  priv disabled : Bool
  priv on_toggle : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the switch root element with `role="switch"` and `aria-checked`.
pub fn[Msg, R] SwitchParts::root(
  self : SwitchParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let next = !self.checked
  let b = el
    .attr("type", "button")
    .attr("role", "switch")
    .attr("aria-checked", if self.checked { "true" } else { "false" })
    .attr("data-state", if self.checked { "checked" } else { "unchecked" })
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_toggle)(next))
  }
}

///|
/// Decorate the switch thumb element.
pub fn[Msg, R] SwitchParts::thumb(
  self : SwitchParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("aria-hidden", "true")
  .attr("data-state", if self.checked { "checked" } else { "unchecked" })
}

///|
/// Render a headless accessible switch (`kit_switch`).
pub fn[Props, Msg, R] kit_switch(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (SwitchParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ checked, disabled, on_toggle, phantom: None, })
}

///|
/// Compute the next enabled index for roving keyboard focus (`ArrowRight`/`ArrowDown`/`ArrowLeft`/`ArrowUp`/`Home`/`End`).
pub fn roving_next_index(
  enabled : ArrayView[Bool],
  current : Int32,
  key : String,
  loop_focus~ : Bool = true,
) -> Int32? {
  let n = enabled.length()
  if n == 0 {
    return None
  }
  match key {
    "Home" => {
      for i in 0..<n {
        if enabled[i] {
          return Some(i)
        }
      }
      None
    }
    "End" => {
      let mut i = n - 1
      while i >= 0 {
        if enabled[i] {
          return Some(i)
        }
        i -= 1
      }
      None
    }
    "ArrowRight" | "ArrowDown" => {
      let start = if current < 0 || current >= n { -1 } else { current }
      for step in 1..<=n {
        let raw = start + step
        if raw >= n && !loop_focus {
          return None
        }
        let idx = raw % n
        if enabled[idx] {
          return Some(idx)
        }
      }
      None
    }
    "ArrowLeft" | "ArrowUp" => {
      let start = if current < 0 || current >= n { n } else { current }
      for step in 1..<=n {
        let raw = start - step
        if raw < 0 && !loop_focus {
          return None
        }
        let idx = (raw % n + n) % n
        if enabled[idx] {
          return Some(idx)
        }
      }
      None
    }
    _ => None
  }
}

///|
/// Headless parts handle for `kit_tabs`.
pub struct TabsParts[Msg, R] {
  priv active : String?
  priv disabled_map : Map[String, Bool]
  priv tab_keys : Array[String]
  priv tab_enabled : Array[Bool]
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the tabs root container.
pub fn[Msg, R] TabsParts::root(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("data-tabs-root", self.base_id)
}

///|
/// Decorate the tab list element with `role="tablist"`.
pub fn[Msg, R] TabsParts::list(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ignore(self)
  el.attr("role", "tablist")
}

///|
/// Decorate an individual tab button with `role="tab"`, `aria-selected`, click, and arrow-key navigation.
pub fn[Msg, R] TabsParts::tab(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  key : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.active == Some(key)
  let disabled = self.disabled_map.get(key).unwrap_or(false)
  let b = el
    .attr("type", "button")
    .attr("role", "tab")
    .id(self.base_id + "-tab-" + key)
    .attr("aria-selected", if selected { "true" } else { "false" })
    .attr("aria-controls", self.base_id + "-panel-" + key)
    .attr("tabindex", if selected { "0" } else { "-1" })
    .attr("data-state", if selected { "active" } else { "inactive" })
    .bool_attr("disabled", disabled)
  if disabled {
    b
  } else {
    let mut cur_idx = -1
    for i, k in self.tab_keys {
      if k == key {
        cur_idx = i
        break
      }
    }
    b
    .on_click((self.on_select)(key))
    .on_key_down(
      fn(k) {
        if k == "ArrowLeft" || k == "ArrowRight" || k == "Home" || k == "End" {
          match roving_next_index(self.tab_enabled, cur_idx, k) {
            Some(next_i) => Some((self.on_select)(self.tab_keys[next_i]))
            None => None
          }
        } else {
          None
        }
      },
      prevent_default=true,
    )
  }
}

///|
/// Decorate a tab panel element with `role="tabpanel"` and `hidden` when inactive.
pub fn[Msg, R] TabsParts::panel(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  key : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.active == Some(key)
  el
  .attr("role", "tabpanel")
  .id(self.base_id + "-panel-" + key)
  .attr("aria-labelledby", self.base_id + "-tab-" + key)
  .bool_attr("hidden", !selected)
}

///|
/// Render headless accessible tabs (`kit_tabs`).
pub fn[Props, Msg, R] kit_tabs(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  tabs~ : ArrayView[(String, Bool)],
  on_select~ : (String) -> Msg,
  view~ : (TabsParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let disabled_map : Map[String, Bool] = Map([])
  let tab_keys : Array[String] = []
  let tab_enabled : Array[Bool] = []
  for pair in tabs {
    disabled_map[pair.0] = pair.1
    tab_keys.push(pair.0)
    tab_enabled.push(!pair.1)
  }
  view({
    active: value,
    disabled_map,
    tab_keys,
    tab_enabled,
    on_select,
    base_id: h.id("tabs"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_dialog`.
pub struct DialogParts[Msg, R] {
  priv open : Bool
  priv modal : Bool
  priv top_layer : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate a trigger button that opens the dialog.
pub fn[Msg, R] DialogParts::trigger(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-haspopup", "dialog")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .on_click((self.on_open_change)(true))
}

///|
/// Conditionally decorate the `<dialog>` portal wrapper when `open == true`.
pub fn[Msg, R] DialogParts::portal(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  let base = if self.top_layer {
    el
    .attr("popover", "manual")
    .attr("data-state", "open")
    .attr("tabindex", "-1")
  } else {
    el.bool_attr("open", true).attr("data-state", "open")
  }
  Some(
    base.on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else {
          None
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Decorate the dialog backdrop overlay element.
pub fn[Msg, R] DialogParts::backdrop(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.attr("data-dialog-backdrop", "").on_click((self.on_open_change)(false))
}

///|
/// Decorate the dialog popup surface with `role="dialog"`, `aria-modal`, and label links.
pub fn[Msg, R] DialogParts::popup(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("role", "dialog")
  .attr("aria-modal", if self.modal { "true" } else { "false" })
  .attr("aria-labelledby", self.base_id + "-title")
  .attr("aria-describedby", self.base_id + "-desc")
}

///|
/// Decorate the dialog title heading with the linked `id`.
pub fn[Msg, R] DialogParts::title(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-title")
}

///|
/// Decorate the dialog description paragraph with the linked `id`.
pub fn[Msg, R] DialogParts::description(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-desc")
}

///|
/// Decorate a close button that requests closing the dialog.
pub fn[Msg, R] DialogParts::close(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.attr("type", "button").on_click((self.on_open_change)(false))
}

///|
/// Render a headless accessible dialog (`kit_dialog`).
pub fn[Props, Msg, R] kit_dialog(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  modal~ : Bool = true,
  top_layer~ : Bool = false,
  view~ : (DialogParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({
    open,
    modal,
    top_layer,
    on_open_change,
    base_id: h.id("dialog"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_collapsible`.
pub struct CollapsibleParts[Msg, R] {
  priv open : Bool
  priv disabled : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the collapsible root container.
pub fn[Msg, R] CollapsibleParts::root(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("data-state", if self.open { "open" } else { "closed" })
}

///|
/// Decorate the collapsible toggle button with `aria-expanded` and `aria-controls`.
pub fn[Msg, R] CollapsibleParts::trigger(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let b = el
    .attr("type", "button")
    .attr("aria-expanded", if self.open { "true" } else { "false" })
    .attr("aria-controls", self.base_id + "-panel")
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_open_change)(!self.open))
  }
}

///|
/// Decorate the collapsible content panel.
pub fn[Msg, R] CollapsibleParts::panel(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-panel").bool_attr("hidden", !self.open)
}

///|
/// Render a headless collapsible region (`kit_collapsible`).
pub fn[Props, Msg, R] kit_collapsible(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CollapsibleParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({
    open,
    disabled,
    on_open_change,
    base_id: h.id("collapsible"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_accordion`.
pub struct AccordionParts[Msg, R] {
  priv base_id : String
  priv phantom_m : Msg?
  priv phantom_r : R?
}

///|
/// Decorate the accordion root element.
pub fn[Msg, R] AccordionParts::root(
  self : AccordionParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom_m
  let _ = self.phantom_r
  el.attr("data-accordion", self.base_id)
}

///|
/// Render a headless accordion container (`kit_accordion`).
pub fn[Props, Msg, R] kit_accordion(
  h : @Ui.ViewCtx[Props],
  view~ : (AccordionParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ base_id: h.id("accordion"), phantom_m: None, phantom_r: None, })
}

///|
/// Render an individual headless accordion item (`kit_accordion_item`).
pub fn[Props, Msg, R] kit_accordion_item(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CollapsibleParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  kit_collapsible(h, open~, on_open_change~, disabled~, view~)
}

///|
/// Headless parts handle for `kit_radio_group`.
pub struct RadioGroupParts[Msg, R] {
  priv value : String?
  priv item_keys : Array[String]
  priv item_enabled : Array[Bool]
  priv on_change : (String) -> Msg
  priv phantom : R?
}

///|
/// Decorate the radio group container with `role="radiogroup"`.
pub fn[Msg, R] RadioGroupParts::root(
  self : RadioGroupParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("role", "radiogroup")
}

///|
/// Decorate a radio item with `role="radio"`, `aria-checked`, click, and arrow-key navigation.
pub fn[Msg, R] RadioGroupParts::item(
  self : RadioGroupParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  item_value : String,
  disabled~ : Bool = false,
) -> @Ui.ViewBuilder[Msg, R] {
  let checked = self.value == Some(item_value)
  let b = el
    .attr("type", "button")
    .attr("role", "radio")
    .attr("aria-checked", if checked { "true" } else { "false" })
    .attr("tabindex", if checked { "0" } else { "-1" })
    .bool_attr("disabled", disabled)
  if disabled {
    b
  } else {
    let mut cur_idx = -1
    for i, k in self.item_keys {
      if k == item_value {
        cur_idx = i
        break
      }
    }
    let clicked = b.on_click((self.on_change)(item_value))
    if self.item_keys.is_empty() {
      clicked
    } else {
      clicked.on_key_down(
        fn(k) {
          match roving_next_index(self.item_enabled, cur_idx, k) {
            Some(next_i) => Some((self.on_change)(self.item_keys[next_i]))
            None => None
          }
        },
        prevent_default=true,
      )
    }
  }
}

///|
/// Render a headless accessible radio group (`kit_radio_group`).
pub fn[Props, Msg, R] kit_radio_group(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  on_change~ : (String) -> Msg,
  items? : ArrayView[(String, Bool)],
  view~ : (RadioGroupParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  let item_keys : Array[String] = []
  let item_enabled : Array[Bool] = []
  match items {
    Some(list) =>
      for pair in list {
        item_keys.push(pair.0)
        item_enabled.push(!pair.1)
      }
    None => ()
  }
  view({ value, item_keys, item_enabled, on_change, phantom: None, })
}

///|
/// Headless parts handle for `kit_tooltip`.
pub struct TooltipParts[Msg, R] {
  priv open : Bool
  priv base_id : String
  priv on_open_change : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the tooltip trigger element with hover/focus handlers and `aria-describedby`.
pub fn[Msg, R] TooltipParts::trigger(
  self : TooltipParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let b = el
    .on("mouseenter", (self.on_open_change)(true))
    .on("mouseleave", (self.on_open_change)(false))
    .on("focus", (self.on_open_change)(true))
    .on("blur", (self.on_open_change)(false))
  if self.open {
    b.attr("aria-describedby", self.base_id + "-tip")
  } else {
    b
  }
}

///|
/// Decorate the tooltip popup element when open.
pub fn[Msg, R] TooltipParts::popup(
  self : TooltipParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(el.id(self.base_id + "-tip").attr("role", "tooltip"))
}

///|
/// Render a headless tooltip (`kit_tooltip`).
pub fn[Props, Msg, R] kit_tooltip(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  view~ : (TooltipParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ open, base_id: h.id("tooltip"), on_open_change, phantom: None, })
}

///|
/// Headless parts handle for `kit_popover`.
pub struct PopoverParts[Msg, R] {
  priv open : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the popover trigger button.
pub fn[Msg, R] PopoverParts::trigger(
  self : PopoverParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .attr("aria-controls", self.base_id + "-popup")
  .on_click((self.on_open_change)(!self.open))
}

///|
/// Conditionally decorate the popover popup when open.
pub fn[Msg, R] PopoverParts::popup(
  self : PopoverParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(
    el
    .id(self.base_id + "-popup")
    .attr("popover", "manual")
    .on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else {
          None
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Render a headless popover (`kit_popover`).
pub fn[Props, Msg, R] kit_popover(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  view~ : (PopoverParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ open, on_open_change, base_id: h.id("popover"), phantom: None, })
}

///|
/// Headless parts handle for `kit_select`.
pub struct SelectParts[Msg, R] {
  priv open : Bool
  priv value : String?
  priv option_keys : Array[String]
  priv option_enabled : Array[Bool]
  priv on_open_change : (Bool) -> Msg
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the select trigger button (`role="combobox"`) with click and arrow-key navigation.
pub fn[Msg, R] SelectParts::trigger(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let mut cur_idx = -1
  match self.value {
    Some(v) =>
      for i, k in self.option_keys {
        if k == v {
          cur_idx = i
          break
        }
      }
    None => ()
  }
  el
  .attr("type", "button")
  .attr("role", "combobox")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .attr("aria-controls", self.base_id + "-listbox")
  .on_click((self.on_open_change)(!self.open))
  .on_key_down(
    fn(k) {
      if k == "Escape" && self.open {
        Some((self.on_open_change)(false))
      } else if !self.open && (k == "ArrowDown" || k == "ArrowUp") {
        Some((self.on_open_change)(true))
      } else if self.open && !self.option_keys.is_empty() {
        match roving_next_index(self.option_enabled, cur_idx, k) {
          Some(next_i) => Some((self.on_select)(self.option_keys[next_i]))
          None => None
        }
      } else {
        None
      }
    },
    prevent_default=true,
  )
}

///|
/// Decorate the select popup listbox when open.
pub fn[Msg, R] SelectParts::listbox(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(el.id(self.base_id + "-listbox").attr("role", "listbox"))
}

///|
/// Decorate a selectable option (`role="option"`, `aria-selected`).
pub fn[Msg, R] SelectParts::option(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  option_value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.value == Some(option_value)
  el
  .attr("role", "option")
  .attr("aria-selected", if selected { "true" } else { "false" })
  .on_click((self.on_select)(option_value))
}

///|
/// Render a headless select widget (`kit_select`).
pub fn[Props, Msg, R] kit_select(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String?,
  on_open_change~ : (Bool) -> Msg,
  on_select~ : (String) -> Msg,
  options? : ArrayView[(String, Bool)],
  view~ : (SelectParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let option_keys : Array[String] = []
  let option_enabled : Array[Bool] = []
  match options {
    Some(list) =>
      for pair in list {
        option_keys.push(pair.0)
        option_enabled.push(!pair.1)
      }
    None => ()
  }
  view({
    open,
    value,
    option_keys,
    option_enabled,
    on_open_change,
    on_select,
    base_id: h.id("select"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_progress`.
pub struct ProgressParts[Msg, R] {
  priv value : Double?
  priv min : Double
  priv max : Double
  priv phantom_m : Msg?
  priv phantom_r : R?
}

///|
/// Decorate the progress bar root with `role="progressbar"` and `aria-value*`.
pub fn[Msg, R] ProgressParts::root(
  self : ProgressParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom_m
  let _ = self.phantom_r
  let b = el
    .attr("role", "progressbar")
    .attr("aria-valuemin", self.min.to_string())
    .attr("aria-valuemax", self.max.to_string())
  match self.value {
    Some(v) => b.attr("aria-valuenow", v.to_string())
    None => b.attr("data-indeterminate", "true")
  }
}

///|
/// Render a headless accessible progress bar (`kit_progress`).
pub fn[Props, Msg, R] kit_progress(
  h : @Ui.ViewCtx[Props],
  value~ : Double?,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  view~ : (ProgressParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ value, min, max, phantom_m: None, phantom_r: None, })
}

///|
/// Headless parts handle for `kit_slider`.
pub struct SliderParts[Msg, R] {
  priv value : Double
  priv min : Double
  priv max : Double
  priv step : Double
  priv on_change : (Double) -> Msg
  priv phantom : R?
}

///|
/// Decorate the slider thumb with `role="slider"`, `aria-value*`, and arrow-key stepping.
pub fn[Msg, R] SliderParts::thumb(
  self : SliderParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("role", "slider")
  .attr("tabindex", "0")
  .attr("aria-valuemin", self.min.to_string())
  .attr("aria-valuemax", self.max.to_string())
  .attr("aria-valuenow", self.value.to_string())
  .on_key_down(
    fn(k) {
      match k {
        "ArrowRight" | "ArrowUp" => {
          let next = self.value + self.step
          Some((self.on_change)(if next > self.max { self.max } else { next }))
        }
        "ArrowLeft" | "ArrowDown" => {
          let next = self.value - self.step
          Some((self.on_change)(if next < self.min { self.min } else { next }))
        }
        "Home" => Some((self.on_change)(self.min))
        "End" => Some((self.on_change)(self.max))
        _ => None
      }
    },
    prevent_default=true,
  )
}

///|
/// Render a headless accessible slider (`kit_slider`).
pub fn[Props, Msg, R] kit_slider(
  h : @Ui.ViewCtx[Props],
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  view~ : (SliderParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ value, min, max, step, on_change, phantom: None, })
}

///|
/// Keyboard typeahead buffer stored in a component `Model`.
#derive(Eq, Debug)
pub struct TypeaheadState {
  typed : String
  typed_from : Int32
  matched : Int32
}

///|
/// Create an empty `TypeaheadState`.
pub fn TypeaheadState::initial() -> TypeaheadState {
  { typed: "", typed_from: -1, matched: -1, }
}

///|
/// Return whether the user is actively typing a prefix.
pub fn TypeaheadState::is_typing(self : TypeaheadState) -> Bool {
  self.typed != ""
}

///|
/// Clear the typed buffer while keeping the last matched index.
pub fn TypeaheadState::reset(self : TypeaheadState) -> TypeaheadState {
  { ..self, typed: "", }
}

///|
/// Advance typeahead search across `labels` starting from `current_index`.
pub fn TypeaheadState::advance(
  self : TypeaheadState,
  ch : String,
  labels : ArrayView[String],
  current_index~ : Int32 = -1,
) -> TypeaheadState {
  let query = (self.typed + ch).to_lower()
  let n = labels.length()
  if n == 0 {
    return { typed: query, typed_from: current_index, matched: -1, }
  }
  let start = if self.typed == "" {
    if current_index >= 0 {
      (current_index + 1) % n
    } else {
      0
    }
  } else if self.typed_from >= 0 {
    self.typed_from
  } else {
    0
  }
  for offset in 0..<n {
    let idx = (start + offset) % n
    if labels[idx].to_lower().has_prefix(query) {
      return { typed: query, typed_from: start, matched: idx, }
    }
  }
  { typed: query, typed_from: start, matched: -1, }
}

///|
/// Visible window bounds `(start_index, end_index_exclusive, top_offset_px, total_height_px)` for virtualized lists.
#derive(Eq, Debug)
pub(all) struct VirtualWindow {
  start : Int32
  end : Int32
  offset_top : Double
  total_height : Double
}

///|
/// Compute the visible item range for a fixed-height virtual list.
pub fn virtual_list_window(
  count~ : Int32,
  item_height~ : Double,
  scroll_top~ : Double,
  viewport_height~ : Double,
  overscan~ : Int32 = 2,
) -> VirtualWindow {
  if count <= 0 || item_height <= 0.0 {
    return { start: 0, end: 0, offset_top: 0.0, total_height: 0.0, }
  }
  let raw_start = (scroll_top / item_height).to_int() - overscan
  let start = if raw_start < 0 {
    0
  } else if raw_start > count {
    count
  } else {
    raw_start
  }
  let visible = (viewport_height / item_height).ceil().to_int() +
    overscan * 2 +
    1
  let raw_end = start + visible
  let end = if raw_end > count { count } else { raw_end }
  {
    start,
    end,
    offset_top: start.to_double() * item_height,
    total_height: count.to_double() * item_height,
  }
}

///|
/// Headless parts handle for `kit_alert_dialog` (`role="alertdialog"`).
pub struct AlertDialogParts[Msg, R] {
  priv open : Bool
  priv top_layer : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the trigger button opening the alert dialog.
pub fn[Msg, R] AlertDialogParts::trigger(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-haspopup", "dialog")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .on_click((self.on_open_change)(true))
}

///|
/// Conditionally decorate the `<dialog>` portal wrapper when `open == true`.
pub fn[Msg, R] AlertDialogParts::portal(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  let base = if self.top_layer {
    el
    .attr("popover", "manual")
    .attr("data-state", "open")
    .attr("tabindex", "-1")
  } else {
    el.bool_attr("open", true).attr("data-state", "open")
  }
  Some(
    base.on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else {
          None
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Decorate the alert dialog backdrop overlay.
pub fn[Msg, R] AlertDialogParts::backdrop(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.open
  el.attr("data-alert-dialog-backdrop", "")
}

///|
/// Decorate the alert dialog popup surface with `role="alertdialog"` and `aria-modal="true"`.
pub fn[Msg, R] AlertDialogParts::popup(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("role", "alertdialog")
  .attr("aria-modal", "true")
  .attr("aria-labelledby", self.base_id + "-title")
  .attr("aria-describedby", self.base_id + "-desc")
}

///|
/// Decorate the alert dialog title heading.
pub fn[Msg, R] AlertDialogParts::title(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-title")
}

///|
/// Decorate the alert dialog description element.
pub fn[Msg, R] AlertDialogParts::description(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-desc")
}

///|
/// Decorate the cancel button that dismisses the alert dialog.
pub fn[Msg, R] AlertDialogParts::cancel(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.attr("type", "button").on_click((self.on_open_change)(false))
}

///|
/// Decorate the destructive/confirm action button inside the alert dialog.
pub fn[Msg, R] AlertDialogParts::action(
  self : AlertDialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  on_confirm : Msg,
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.base_id
  el.attr("type", "button").on_click(on_confirm)
}

///|
/// Render a headless accessible alert dialog (`kit_alert_dialog`).
pub fn[Props, Msg, R] kit_alert_dialog(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  top_layer~ : Bool = false,
  view~ : (AlertDialogParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({
    open,
    top_layer,
    on_open_change,
    base_id: h.id("alertdialog"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_menu` (`role="menu"` / `role="menuitem"`).
pub struct MenuParts[Msg, R] {
  priv open : Bool
  priv item_keys : Array[String]
  priv item_enabled : Array[Bool]
  priv active_index : Int32
  priv on_open_change : (Bool) -> Msg
  priv on_active_change : (Int32) -> Msg
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the menu trigger button (`aria-haspopup="menu"`, `aria-expanded`).
pub fn[Msg, R] MenuParts::trigger(
  self : MenuParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-haspopup", "menu")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .attr("aria-controls", self.base_id + "-menu")
  .on_click((self.on_open_change)(!self.open))
  .on_key_down(
    fn(k) {
      if k == "ArrowDown" && !self.open {
        Some((self.on_open_change)(true))
      } else if k == "Escape" && self.open {
        Some((self.on_open_change)(false))
      } else {
        None
      }
    },
    prevent_default=true,
  )
}

///|
/// Conditionally decorate the menu container (`role="menu"`) when open.
pub fn[Msg, R] MenuParts::content(
  self : MenuParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(
    el
    .id(self.base_id + "-menu")
    .attr("role", "menu")
    .on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else if k == "Enter" || k == " " {
          if self.active_index >= 0 &&
            self.active_index < self.item_keys.length() &&
            self.item_enabled[self.active_index] {
            Some((self.on_select)(self.item_keys[self.active_index]))
          } else {
            None
          }
        } else {
          match roving_next_index(self.item_enabled, self.active_index, k) {
            Some(next_i) => Some((self.on_active_change)(next_i))
            None => None
          }
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Decorate an individual menu item (`role="menuitem"`).
pub fn[Msg, R] MenuParts::item(
  self : MenuParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  key : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut idx = -1
  let mut disabled = false
  for i, k in self.item_keys {
    if k == key {
      idx = i
      disabled = !self.item_enabled[i]
      break
    }
  }
  let active = idx >= 0 && idx == self.active_index
  let b = el
    .attr("type", "button")
    .attr("role", "menuitem")
    .attr("tabindex", if active { "0" } else { "-1" })
    .attr("data-highlighted", if active { "true" } else { "false" })
    .bool_attr("disabled", disabled)
  if disabled {
    b
  } else {
    b.on_click((self.on_select)(key))
  }
}

///|
/// Render a headless accessible menu (`kit_menu`).
pub fn[Props, Msg, R] kit_menu(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  items~ : ArrayView[(String, Bool)],
  active_index~ : Int32 = 0,
  on_open_change~ : (Bool) -> Msg,
  on_active_change~ : (Int32) -> Msg,
  on_select~ : (String) -> Msg,
  view~ : (MenuParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let item_keys : Array[String] = []
  let item_enabled : Array[Bool] = []
  for pair in items {
    item_keys.push(pair.0)
    item_enabled.push(!pair.1)
  }
  view({
    open,
    item_keys,
    item_enabled,
    active_index,
    on_open_change,
    on_active_change,
    on_select,
    base_id: h.id("menu"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_combobox` (`role="combobox"` + `role="listbox"`).
pub struct ComboboxParts[Msg, R] {
  priv open : Bool
  priv value : String
  priv option_keys : Array[String]
  priv option_enabled : Array[Bool]
  priv active_index : Int32
  priv on_input : (String) -> Msg
  priv on_open_change : (Bool) -> Msg
  priv on_active_change : (Int32) -> Msg
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the combobox text `<input>` with ARIA combobox attributes and keyboard navigation.
pub fn[Msg, R] ComboboxParts::input(
  self : ComboboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let base = el
    .attr("role", "combobox")
    .attr("aria-autocomplete", "list")
    .attr("aria-expanded", if self.open { "true" } else { "false" })
    .attr("aria-controls", self.base_id + "-listbox")
    .prop_str("value", self.value)
    .on_input(self.on_input)
    .on_key_down(
      fn(k) {
        if k == "Escape" && self.open {
          Some((self.on_open_change)(false))
        } else if k == "Enter" &&
          self.open &&
          self.active_index >= 0 &&
          self.active_index < self.option_keys.length() &&
          self.option_enabled[self.active_index] {
          Some((self.on_select)(self.option_keys[self.active_index]))
        } else if k == "ArrowDown" || k == "ArrowUp" {
          if !self.open {
            Some((self.on_open_change)(true))
          } else {
            match roving_next_index(self.option_enabled, self.active_index, k) {
              Some(next_i) => Some((self.on_active_change)(next_i))
              None => None
            }
          }
        } else {
          None
        }
      },
      prevent_default=true,
    )
  if self.open &&
    self.active_index >= 0 &&
    self.active_index < self.option_keys.length() {
    base.attr(
      "aria-activedescendant",
      self.base_id + "-opt-" + self.active_index.to_string(),
    )
  } else {
    base
  }
}

///|
/// Conditionally decorate the combobox `role="listbox"` popup when open.
pub fn[Msg, R] ComboboxParts::listbox(
  self : ComboboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(el.id(self.base_id + "-listbox").attr("role", "listbox"))
}

///|
/// Decorate an option element (`role="option"`) inside `kit_combobox`.
pub fn[Msg, R] ComboboxParts::option(
  self : ComboboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  option_value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut idx = -1
  let mut disabled = false
  for i, k in self.option_keys {
    if k == option_value {
      idx = i
      disabled = !self.option_enabled[i]
      break
    }
  }
  let active = idx >= 0 && idx == self.active_index
  let b = el
    .id(self.base_id + "-opt-" + idx.to_string())
    .attr("role", "option")
    .attr("aria-selected", if active { "true" } else { "false" })
    .attr("data-highlighted", if active { "true" } else { "false" })
    .bool_attr("aria-disabled", disabled)
  if disabled {
    b
  } else {
    b.on_click((self.on_select)(option_value))
  }
}

///|
/// Render a headless accessible combobox (`kit_combobox`).
pub fn[Props, Msg, R] kit_combobox(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String,
  options~ : ArrayView[(String, Bool)],
  active_index~ : Int32 = -1,
  on_input~ : (String) -> Msg,
  on_open_change~ : (Bool) -> Msg,
  on_active_change~ : (Int32) -> Msg,
  on_select~ : (String) -> Msg,
  view~ : (ComboboxParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let option_keys : Array[String] = []
  let option_enabled : Array[Bool] = []
  for pair in options {
    option_keys.push(pair.0)
    option_enabled.push(!pair.1)
  }
  view({
    open,
    value,
    option_keys,
    option_enabled,
    active_index,
    on_input,
    on_open_change,
    on_active_change,
    on_select,
    base_id: h.id("combobox"),
    phantom: None,
  })
}
