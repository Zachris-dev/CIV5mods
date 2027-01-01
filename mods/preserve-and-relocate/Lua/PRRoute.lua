-- Search a graph of revealed, safe, passable hexes. The adapter performs native
-- movement checks and supplies only legal edges. Deterministic breadth-first
-- search gives the shortest path in hex steps (native movement still pays
-- actual terrain/road movement costs).
local Route={}
function Route.find(start, neighbors, isTarget, limit)
    local queue={{node=start,distance=0,first=nil}}
    local seen={[start]=true}
    local head=1
    local fallback=nil
    while head<=#queue and head<=limit do
        local current=queue[head]; head=head+1
        local priority=isTarget(current.node,current.distance)
        if priority==1 then return current end
        if priority==2 and not fallback then fallback=current end
        for _,nextNode in ipairs(neighbors(current.node)) do
            if not seen[nextNode] then
                seen[nextNode]=true
                queue[#queue+1]={node=nextNode,distance=current.distance+1,
                    first=current.first or nextNode}
            end
        end
    end
    return fallback
end
PR_Route=Route
return Route
