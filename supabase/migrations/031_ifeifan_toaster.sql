begin;
set local lock_timeout = '5s';

-- Owner-confirmed toaster listing. This migration only inserts or updates this
-- exact product/variant and its category; it does not touch other catalogue data.
do $toaster$
declare
  v_category_id uuid;
  v_product_id uuid;
  v_variant_id uuid;
  product_matches integer;
  variant_matches integer;
  existing_brand text;
  existing_name text;
  existing_key text;
  existing_product_id uuid;
  existing_variant_key text;
  owner_confirmed_at timestamptz := timestamptz '2026-12-18 00:00:00+05';
  toaster_specs jsonb := jsonb_build_object(
    'Brand', 'iFeiFan',
    'Color', 'Stainless Steel + Black',
    'Material', 'Stainless Steel',
    'Dimensions', '10.31 × 7.44 × 11.38 inches',
    'Capacity', '4 slices',
    'Suitable for', 'Bread, bagels, muffins, waffles',
    'Slots', '4 extra-wide slots',
    'Browning levels', '6 adjustable levels',
    'Functions', 'Defrost, reheat, cancel',
    'Safety', 'Automatic shut-off, overheat protection, cool-touch outer surface',
    'Cleaning', 'Removable crumb tray',
    'Power cord storage', 'Yes'
  );
  toaster_description text := 'Upgrade your breakfast experience with this premium 4-slice digital toaster, designed for convenience, performance, and modern kitchens. Four extra-wide slots accommodate bagels, thick bread, muffins, and more. Six adjustable browning levels and defrost, reheat, and cancel functions make everyday toasting simple. Automatic shut-off, overheat protection, and a cool-touch outer surface add safety, while the removable crumb tray and power-cord storage make cleanup and storage easier.';
  owner_price_source text := 'Owner-confirmed final selling price: $299.90 (2026-12-18)';
begin
  perform pg_advisory_xact_lock(hashtextextended('catalogue:ifeifan-4-slice-toaster', 0));

  insert into public.categories(name)
    values ('Kitchen Appliances')
    on conflict (name) do nothing;
  select id into strict v_category_id
    from public.categories where name = 'Kitchen Appliances';

  select count(*) into product_matches
    from public.products p
   where p.catalogue_key = 'ifeifan-4-slice-toaster'
      or (p.brand = 'iFeiFan' and lower(p.name) = lower('iFeiFan 4-Slice Stainless Steel Digital Toaster'));
  if product_matches > 1 then
    raise exception 'Multiple matching iFeiFan toaster records found; reconcile them before applying this migration';
  end if;

  select p.id, p.brand, p.name, p.catalogue_key
    into v_product_id, existing_brand, existing_name, existing_key
    from public.products p
   where p.catalogue_key = 'ifeifan-4-slice-toaster'
      or (p.brand = 'iFeiFan' and lower(p.name) = lower('iFeiFan 4-Slice Stainless Steel Digital Toaster'))
   for update;

  if found then
    if existing_brand <> 'iFeiFan'
      or existing_name <> 'iFeiFan 4-Slice Stainless Steel Digital Toaster'
      or (existing_key is not null and existing_key <> 'ifeifan-4-slice-toaster') then
      raise exception 'Existing toaster record identity conflicts with the owner-confirmed listing';
    end if;
    update public.products
       set category_id = v_category_id,
           name = 'iFeiFan 4-Slice Stainless Steel Digital Toaster',
           brand = 'iFeiFan',
           model = '4-Slice Digital Toaster',
           description = toaster_description,
           specifications = toaster_specs,
           keywords = array['toaster', 'iFeiFan', 'four-slice', 'digital toaster'],
           product_type = 'Toaster',
           catalogue_key = 'ifeifan-4-slice-toaster',
           price_label = 'Store selling price',
           catalogue_note = 'Owner-confirmed final price $299.90 and stock of 10 units on 2026-12-18.',
           demo_only = false,
           published = true,
           featured = false,
           verification_source = 'Owner-provided product details and image; price and stock confirmed by the owner on 2026-12-18',
           verified_at = owner_confirmed_at
     where id = v_product_id;
  else
    insert into public.products (
      category_id, name, brand, model, description, specifications, keywords,
      product_type, catalogue_key, price_label, catalogue_note, demo_only,
      published, featured, verification_source, verified_at
    ) values (
      v_category_id, 'iFeiFan 4-Slice Stainless Steel Digital Toaster', 'iFeiFan',
      '4-Slice Digital Toaster', toaster_description, toaster_specs,
      array['toaster', 'iFeiFan', 'four-slice', 'digital toaster'], 'Toaster',
      'ifeifan-4-slice-toaster', 'Store selling price',
      'Owner-confirmed final price $299.90 and stock of 10 units on 2026-12-18.',
      false, true, false,
      'Owner-provided product details and image; price and stock confirmed by the owner on 2026-12-18',
      owner_confirmed_at
    ) returning id into v_product_id;
  end if;

  select count(*) into variant_matches
    from public.product_variants v
   where v.catalogue_key = 'ifeifan-4-slice-toaster/steel-black/4-slice-digital'
      or v.sku = 'STORE-IFEIFAN-4SLICE-TOASTER'
      or (v.product_id = v_product_id and v.color = 'Stainless Steel + Black'
          and v.configuration = '4-Slice Digital Toaster');
  if variant_matches > 1 then
    raise exception 'Multiple matching iFeiFan toaster variants found; reconcile them before applying this migration';
  end if;

  select v.id, v.product_id, v.catalogue_key
    into v_variant_id, existing_product_id, existing_variant_key
    from public.product_variants v
   where v.catalogue_key = 'ifeifan-4-slice-toaster/steel-black/4-slice-digital'
      or v.sku = 'STORE-IFEIFAN-4SLICE-TOASTER'
      or (v.product_id = v_product_id and v.color = 'Stainless Steel + Black'
          and v.configuration = '4-Slice Digital Toaster')
   for update;

  if found then
    if existing_product_id <> v_product_id
      or (existing_variant_key is not null and existing_variant_key <> 'ifeifan-4-slice-toaster/steel-black/4-slice-digital') then
      raise exception 'Existing toaster SKU or variant identity conflicts with the owner-confirmed listing';
    end if;
    update public.product_variants
       set product_id = v_product_id,
           sku = 'STORE-IFEIFAN-4SLICE-TOASTER',
           color = 'Stainless Steel + Black',
           configuration = '4-Slice Digital Toaster',
           price_cents = 29990,
           currency = 'USD',
           price_source = owner_price_source,
           price_verified_at = owner_confirmed_at,
           specifications = '{}'::jsonb,
           image_path = 'images/products/ifeifan-4-slice-toaster.png',
           image_source = 'Owner-supplied product image; commercial use confirmed by owner',
           image_permission = 'approved',
           image_verified_at = owner_confirmed_at,
           catalogue_key = 'ifeifan-4-slice-toaster/steel-black/4-slice-digital',
           catalogue_visible = true,
           active = true
     where id = v_variant_id;
  else
    insert into public.product_variants (
      product_id, sku, color, configuration, price_cents, currency,
      price_source, price_verified_at, specifications, image_path, image_source,
      image_permission, image_verified_at, catalogue_key, catalogue_visible, active
    ) values (
      v_product_id, 'STORE-IFEIFAN-4SLICE-TOASTER', 'Stainless Steel + Black',
      '4-Slice Digital Toaster', 29990, 'USD', owner_price_source, owner_confirmed_at,
      '{}'::jsonb, 'images/products/ifeifan-4-slice-toaster.png',
      'Owner-supplied product image; commercial use confirmed by owner',
      'approved', owner_confirmed_at,
      'ifeifan-4-slice-toaster/steel-black/4-slice-digital', true, true
    ) returning id into v_variant_id;
  end if;

  perform set_config('store.inventory_reason', 'Owner-confirmed opening stock of 10 toaster units', true);
  insert into public.inventory(variant_id, quantity, provisional)
    values (v_variant_id, 10, false)
  on conflict (variant_id) do update
    set quantity = excluded.quantity,
        provisional = false;
end;
$toaster$;

notify pgrst, 'reload schema';
commit;
