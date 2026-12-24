------
-- refs::
--     urls = https://github.com/pfradin/luadraw/discussions/149#discussioncomment-14980701
------

------
-- prototype::
--    Mat: one matrice given as one table of tables of numbers.
--
--    bl_corner: bottom-left corner of the matrix bounding box
--        ("lb" is for "left bottom").
--
--    vect_cols: column-direction vector.
--
--    vect_rows: row-direction vector.
--
--    :return: corners of the matrix bounding box (bottom-left,
--        bottom-right, top-right and to top-left)
------
local function matkernel_get_border_vertices(
  Mat,
  bl_corner,
  vect_cols,
  vect_rows
)
  local nb_rows = #Mat
  local nb_cols = #Mat[1]

  return {
    bl_corner,
    bl_corner + nb_cols * vect_cols,
    bl_corner + nb_cols * vect_cols + nb_rows * vect_rows,
    bl_corner + nb_rows * vect_rows
  }
end


------
-- prototype::
--    dist: distance between the two matrices.
--
--    mat_in: initial matrix.
--
--    mat_out: computed matrix.
--
--    :return: 3D bounding box for both matrix representations.
------
function matkernel_getbbox3d(dist, mat_in, mat_out)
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
--    P:
--
--    u:
--
--    v:
--
--    focus:
--
--    nb_rows:
--
--    :return:
------
local function corners(
  P, u, v,
  focus,
  nb_rows
)
  if type(focus[1]) == "number" then
    focus = {focus, {0, 0}}
  end

  local start = P + (focus[1][2] - 1)*u + (nb_rows - focus[1][1] + 1)*v

  local d_row, d_col = focus[2][1], focus[2][2]
  d_row = d_row + 1
  d_col = d_col + 1

  return {
    start,
    start - d_row*v,
    start + d_col*u - d_row*v,
    start + d_col*u
  }
end


------
-- prototype::
--    Mat:
--
--    P:
--
--    u:
--
--    v:
--
--    focus:
--
--    :action:
------
function luadraw.graph3d:Dmatgrid(
  Mat,
  P, u, v,
  focus
)
  local nb_rows = #Mat
  local nb_cols = #Mat[1]

  local vertices = matkernel_get_border_vertices(
    Mat,
    P, u, v
  )

  self:Dpolyline3d(
    vertices,
    true,
    "fill = white, draw = none"
)

  if focus ~= nil then
    self:Dpolyline3d(
      corners(P, u, v, focus, nb_rows),
      true,
      "fill = yellow, draw = none"
    )
  end

  self:Dpolyline3d(
    vertices,
    true,
    "blue, line width = 0.8pt"
  )

  for i = 1, nb_cols - 1 do
    self:Dpolyline3d(
      {
        {P + i*u, P + i*u + nb_rows*v},
      },
      "blue, line width = 0.4pt"
    )
  end

  for j = 1, nb_rows - 1 do
    self:Dpolyline3d(
      {
        {P + j*v, P + j*v + nb_cols*u},
      },
      "blue, line width = 0.4pt"
    )
  end

  for j = 1, nb_rows do
    for i = 1, nb_cols do
      self:Dlabel3d(
        "$" .. Mat[1 + nb_rows - j][i] .. "$",
        P + (j - 0.5)*v + (i - 0.5)*u,
        {
          dir = {u, v}
        }
      )
    end
  end
end


------
-- prototype::
--    dist:
--
--    MatIn:
--
--    MatOut:
--
--    foc_in:
--
--    foc_out:
--
--    :action:
------
function luadraw.graph3d:Dmatkernel(
  dist,
  MatIn, MatOut,
  foc_in, foc_out
)
  local ld = luadraw
  local M  = ld.pt3d.M

  local O_in, O_out = M(dist, 0, 0), M(-dist, 0, 0)

  local u, v = ld.pt3d.vecJ, ld.pt3d.vecK

  local focus_segs = {}

  if foc_in ~= nil and foc_out ~= nil then
    local seg_pts_in  = corners(O_in, u, v, foc_in, #MatIn)
    local seg_pts_out = corners(O_out, u, v, foc_out, #MatOut)

    for i = 1, 4 do
      focus_segs[i] = {seg_pts_in[i], seg_pts_out[i]}
    end
  end

  self:Dmatgrid(MatOut, O_out, u, v, foc_out)

  self:Dpolyline3d(
    focus_segs,
    "red, line width = 0.4pt"
  )

  self:Dmatgrid(MatIn, O_in, u, v, foc_in)

  self:Dpolyline3d(
    focus_segs,
    "red, dotted, line width = 0.4pt"
  )
end
