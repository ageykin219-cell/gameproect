using Godot;

// Направления полёта, захват, газ и проверка ворот.
public partial class Pilot : CharacterBody3D
{
    private const float MaxSpeed = 62, Range = 185, HookSpeed = 340;
    private readonly Vector3[] anchors = new Vector3[2];
    private readonly float[] travel = new float[2], duration = new float[2];
    private readonly bool[] active = new bool[2];
    private Camera3D camera;
    private float gas = 100, cooldown;
    public bool Boosting { get; private set; }
    public bool GasOn() => Boosting;
    public bool Assist = true;
    private Vector3 sight;
    private bool assisted;
    public Vector3 Sight() => sight;
    public bool Assisted() => assisted;
    public void SetAssist(bool on) => Assist = on;
    public void Setup(Camera3D view) => camera = view;
    public bool Attached(int i) => active[i];
    public bool Latched(int i) => active[i] && travel[i] <= 0;
    public Vector3 Anchor(int i) => anchors[i];
    public float Progress(int i) => active[i] ? 1 - travel[i] / duration[i] : 0;
    public float RopeLength(int i) => active[i] ? anchors[i].DistanceTo(GlobalPosition) : 0;
    public float Fuel() => gas;
    public void Restart(Vector3 start)
    {
        GlobalPosition = start;
        Velocity = Rotation = Vector3.Zero;
        camera.Rotation = new Vector3(0.036f, 0, 0);
        gas = 100; cooldown = 0; Boosting = false;
        Release(0); Release(1);
    }
    public void Release(int i)
    {
        active[i] = false;
        travel[i] = 0;
    }
    // Сначала точный луч, затем кольца вокруг прицела. Лучи не проходят сквозь стены.
    public bool Aim(int index)
    {
        Vector3 eye = camera.GlobalPosition;
        Basis basis = camera.GlobalBasis;
        var q = PhysicsRayQueryParameters3D.Create(eye, eye - basis.Z*Range);
        q.Exclude = new Godot.Collections.Array<Rid> { GetRid() };
        var space = GetWorld3D().DirectSpaceState;
        assisted = false;
        bool found = false;
        float best = Range + 1;
        for (int ring=0; ring<=(Assist ? 4 : 0) && !found; ring++)
        {
            int rays = ring == 0 ? 1 : 12;
            for (int j=0; j<rays; j++)
            {
                float angle = Mathf.Tau*(j+ring*0.5f)/rays;
                Vector3 offset = basis.X*Mathf.Cos(angle) + basis.Y*Mathf.Sin(angle);
                q.To = eye + (-basis.Z + offset*(ring*0.023f)).Normalized()*Range;
                var hit = space.IntersectRay(q);
                if (hit.Count==0) continue;
                Vector3 target = hit["position"].AsVector3();
                float d = eye.DistanceTo(target);
                if (d < 1.4f || d >= best) continue;
                sight=target; best=d; found=true; assisted=ring>0;
            }
        }
        if (found && index>=0)
        {
            anchors[index]=sight;
            active[index]=true;
            duration[index]=travel[index]=Mathf.Max(0.075f,best/HookSpeed);
        }
        return found;
    }
    // Зацеп сохраняется до отпускания кнопки, даже при пересечении троса с фасадом.
    private Vector3 Pull(int i, Vector3 v, float dt)
    {
        if (!active[i]) return Vector3.Zero;
        travel[i]=Mathf.Max(0,travel[i]-dt);
        if (!Latched(i)) return Vector3.Zero;
        Vector3 offset = anchors[i]-GlobalPosition;
        float d = offset.Length();
        if (d < 1.1f) return Vector3.Zero;
        Vector3 direction = offset/d;
        float desired = Mathf.Min(42, (d-1.1f)*3.6f);
        float tension = Mathf.Clamp((desired-v.Dot(direction))*2.4f,0,57);
        return direction*tension;
    }
    public void Fly(double seconds, Vector2 stick, bool boost)
    {
        float dt = (float)seconds;
        Vector3 right = camera.GlobalBasis.X;
        Vector3 v = Velocity;
        Vector3 force = Pull(0,v,dt) + Pull(1,v,dt);
        bool cable = Latched(0) || Latched(1);
        if (Latched(0) && Latched(1)) force *= 0.66f;
        Vector3 aim = Vector3.Zero;
        for (int i=0; i<2; i++)
            if (Latched(i) && RopeLength(i)>1.1f)
                aim += (anchors[i]-GlobalPosition).Normalized();
        aim = aim.Normalized();
        v += (force + Vector3.Down * 17) * dt;
        if (IsOnFloor() && aim.Y > 0.03f && stick.Y >= 0)
            v.Y = Mathf.Max(v.Y, 5);
        if (IsOnFloor() && !cable)
        {
            Vector3 walk=(right*stick.X-GlobalBasis.Z*stick.Y).LimitLength()*10;
            v.X=Mathf.MoveToward(v.X,walk.X,54*dt);
            v.Z=Mathf.MoveToward(v.Z,walk.Z,54*dt);
        }
        else
        {
            // W задаёт подъём только к верхнему зацепу.
            if (stick.Y > 0 && aim.Y > 0)
            {
                float target = Mathf.Min(38, 11 + 54 * aim.Y);
                if (v.Y < target)
                    v.Y = Mathf.MoveToward(v.Y, target, 94 * dt);
            }
            else if (stick.Y < 0 && v.Y > -35)
                v.Y = Mathf.MoveToward(v.Y, -35, 118 * dt);
            else if (stick.Y >= 0)
            {
                v.Y += 12 * Mathf.Clamp(force.Y / 10, 0, 1) * dt;
                if (stick.Y > 0 && cable && v.Y < 0)
                    v.Y *= Mathf.Exp(-3 * dt);
            }
            float side=v.Dot(right);
            if (stick.X!=0 && side*stick.X<30)
                v+=right*(Mathf.MoveToward(side,stick.X*30,
                    (side*stick.X<0?86:55)*dt)-side);
            v*=Mathf.Exp(-0.23f*dt);
        }
        cooldown = Mathf.Max(0, cooldown-dt);
        Boosting = boost && aim.LengthSquared() > 0 && gas > 0;
        if (Boosting)
        {
            float burn = Mathf.Min(dt, gas / 25);
            v += aim * (48 * burn);
            gas = Mathf.Max(0, gas - 25 * burn);
            if (gas < 0.001f) gas = 0;
            cooldown = 0.45f;
        }
        else if (cooldown <= 0 && (!boost || !cable))
            gas = Mathf.Min(100, gas + 12 * dt);
        Velocity = v.LimitLength(MaxSpeed);
        MoveAndSlide();
    }
    public bool Crossed(Vector3 from, Vector3 to, Vector3 centre)
    {
        float dz = to.Z-from.Z;
        if (Mathf.Abs(dz)<0.00001f) return false;
        float t=(centre.Z-from.Z)/dz;
        return t>=0 && t<=1 && from.Lerp(to,t).DistanceTo(centre)<=6.5f;
    }
}
