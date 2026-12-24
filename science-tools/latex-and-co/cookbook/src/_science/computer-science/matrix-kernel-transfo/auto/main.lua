------
-- refs::
--     urls = https://github.com/pfradin/luadraw/discussions/149#discussioncomment-14980701
------

------
-- prototype::
--    Mat : une matrice représentée sous forme de tableau de
--        tableaux de nombres.
--
--    bl_corner : coin inférieur gauche de la boîte englobante
--        de la matrice ("lb" signifie "left bottom").
--
--    vect_rows : vecteur de direction des lignes.
--
--    vect_cols : vecteur de direction des colonnes.
--
--    :return: sommets de la boîte englobante de la matrice
--        (inférieur gauche, inférieur droit, supérieur droit
--        et supérieur gauche)
------
local function matkernel_get_border_vertices(
  Mat,
  bl_corner,
  vect_rows,
  vect_cols
)
  local nb_rows = #Mat
  local nb_cols = #Mat[1]

  return {
    bl_corner,
    bl_corner + nb_cols * vect_rows,
    bl_corner + nb_cols * vect_rows + nb_rows * vect_cols,
    bl_corner + nb_rows * vect_cols
  }
end


------
-- prototype::
--    dist : distance entre les deux matrices.
--
--    mat_in : matrice initiale.
--
--    mat_out : matrice calculée.
--
--    :return: boîte englobante 3D pour les deux représentations
--        matricielles.
------
function matkernel_getbbox3d(
  dist,
  mat_in,
  mat_out
)
  local ld = luadraw

  local M = ld.pt3d.M

  local vecJ = ld.pt3d.vecJ
  local vecK = ld.pt3d.vecK

  local O_in  = M(dist, 0, 0)
  local O_out = M(-dist, 0, 0)

  local all_border_vertices = matkernel_get_border_vertices(
    mat_in,
    O_in, vecJ, vecK
  )

  local out_border_vertices = matkernel_get_border_vertices(
    mat_out,
    O_out, vecJ, vecK
  )

  for i = 1, #out_border_vertices do
    table.insert(
      all_border_vertices,
      out_border_vertices[i]
    )
  end

  local xmin, xmax, ymin, ymax, zmin, zmax = luadraw.getbounds3d(
    all_border_vertices
  )

  return {xmin, xmax, ymin, ymax, zmin, zmax}
end


------
-- prototype::
--    bl_corner: :see: matkernel_get_border_vertices
--
--    vect_rows: :see: matkernel_get_border_vertices
--
--    vect_cols: :see: matkernel_get_border_vertices
--
--    focus: soit une celulle unique au format ''{i, j}'', soit
--        le coin inférieur gauche et les dimensions de la zone
--        surlignée au fomat ''{{i, j}, {nb_lignes, nb_cols}}''.
--
--    mat_nb_rows: nombre total de lignes de la matrice.
--
--    :return: sommets de la zone surlignée dans la matrice
--        (inférieur gauche, inférieur droit, supérieur droit
--        et supérieur gauche)
------
local function matkernel_get_focus_vertices(
  bl_corner,
  vect_rows,
  vect_cols,
  focus,
  mat_nb_rows
)
-- Cible : cas d'une cellule unique.
  if type(focus[1]) == "number" then
    focus = {focus, {0, 0}}
  end

-- Données standardisées pour un traitement unique.
  local start = bl_corner
  start = start + (focus[1][2] - 1) * vect_rows
  start = start + (mat_nb_rows - focus[1][1] + 1) * vect_cols

  local nb_rows = focus[2][1] + 1
  local nb_cols = focus[2][2] + 1

  return {
    start,
    start - nb_rows * vect_cols,
    start - nb_rows * vect_cols + nb_cols * vect_rows,
    start + nb_cols * vect_rows
  }
end


------
-- prototype::
--    Mat: :see: matkernel_get_border_vertices
--
--    bl_corner: :see: matkernel_get_border_vertices
--
--    vect_rows: :see: matkernel_get_border_vertices
--
--    vect_cols::see: matkernel_get_border_vertices
--
--    focus: :see: matkernel_get_focus_vertices
--
--    :action: tracé des entrées de la matrice sur une grille
--        avec, si besoin, une zone mise en évidence.
------
function luadraw.graph3d:Dmatgrid(
  Mat,
  bl_corner,
  vect_rows,
  vect_cols,
  focus
)
  local border_vertices = matkernel_get_border_vertices(
    Mat,
    bl_corner, vect_rows, vect_cols
  )

  self:Dpolyline3d(
    border_vertices,
    true,
    "fill = white, draw = none"
  )

  local nb_rows = #Mat
  local nb_cols = #Mat[1]

  if focus ~= nil then
    self:Dpolyline3d(
      matkernel_get_focus_vertices(
        bl_corner, vect_rows, vect_cols,
        focus,
        nb_rows
      ),
      true,
      "fill = yellow, draw = none"
    )
  end

  self:Dpolyline3d(
    border_vertices,
    true,
    "blue, line width = 0.8pt"
  )

  for i = 1, nb_cols - 1 do
    self:Dpolyline3d(
      {{
        bl_corner + i * vect_rows,
        bl_corner + i * vect_rows + nb_rows * vect_cols
      }},
      "blue, line width = 0.4pt"
    )
  end

  for j = 1, nb_rows - 1 do
    self:Dpolyline3d(
      {{
        bl_corner + j * vect_cols,
        bl_corner + j * vect_cols + nb_cols * vect_rows
      }},
      "blue, line width = 0.4pt"
    )
  end

  for j = 1, nb_rows do
    for i = 1, nb_cols do
      self:Dlabel3d(
        "$" .. Mat[1 + nb_rows - j][i] .. "$",
        bl_corner + (j - 0.5) * vect_cols + (i - 0.5) * vect_rows,
        {dir = {vect_rows, vect_cols}}
      )
    end
  end
end


------
-- prototype::
--    dist: distance entre les deux matrices à représenter.
--
--    MatIn: la matricie initiale.
--
--    MatOut: la matrice calculée via un noyau.
--
--    foc_in: :see: matkernel_get_focus_vertices
--
--    foc_out: :see: matkernel_get_focus_vertices
--
--    :action: tracer les entrées des matrices sur deux grilles
--        avec, si besoin, des zones mises en évidence. Si deux
--        zones sont mises en évidence, des traits rouges relient
--        les coins des zones surlignées.
------
function luadraw.graph3d:Dmatkernel(
  dist,
  MatIn,
  MatOut,
  foc_in,
  foc_out
)
  local ld = luadraw

  local M = ld.pt3d.M

  local O_in  = M(dist, 0, 0)
  local O_out = M(-dist, 0, 0)

  local vecJ = ld.pt3d.vecJ
  local vecK = ld.pt3d.vecK

  local focus_segs = {}

  if foc_in ~= nil and foc_out ~= nil then
    local seg_pts_in = matkernel_get_focus_vertices(
      O_in, vecJ, vecK,
      foc_in,
      #MatIn
    )

    local seg_pts_out = matkernel_get_focus_vertices(
      O_out, vecJ, vecK,
      foc_out,
      #MatOut
    )

    for i = 1, 4 do
      focus_segs[i] = {
        seg_pts_in[i],
        seg_pts_out[i]
      }
    end
  end

  self:Dmatgrid(
    MatOut,
    O_out, vecJ, vecK,
    foc_out
  )

  self:Dpolyline3d(
    focus_segs,
    "red, line width = 0.4pt"
  )

  self:Dmatgrid(
    MatIn,
    O_in, vecJ, vecK,
    foc_in
  )

  self:Dpolyline3d(
    focus_segs,
    "red, dotted, line width = 0.4pt"
  )
end
