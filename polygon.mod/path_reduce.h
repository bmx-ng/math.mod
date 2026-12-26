#pragma once

#include <algorithm>
#include <cmath>
#include <cstring>
#include <utility>
#include <vector>

namespace bmxpath {

struct Point {
    double x,y;
    Point operator+(Point b) const { return {x+b.x,y+b.y}; }
    Point operator-(Point b) const { return {x-b.x,y-b.y}; }
    Point operator*(double k) const { return {x*k,y*k}; }
    bool operator==(Point b) const { return x==b.x && y==b.y; }
    double dot(Point b) const { return x*b.x+y*b.y; }
    double length() const { return std::hypot(x,y); }
    Point unit() const { double d=length(); return {x/d,y/d}; }
};

struct Anchor {
    Point p,in,out;
    bool cubic=false;  // Segment to the next anchor.
    explicit Anchor(Point p):p(p),in(p),out(p) {}
};

bool simplify(std::vector<Point> points,double tolerance,bool closed,std::vector<Anchor>& output);

// BlitzMax SVec2D is a pair of doubles. Copy without aliasing the caller's
// storage or retaining pointers to a managed array.
inline std::vector<Point> readPoints(const void* data,int count) {
    static_assert(sizeof(Point)==2*sizeof(double),"Unexpected point padding");
    std::vector<Point> points(count);
    if (count) std::memcpy(points.data(),data,count*sizeof(Point));
    return points;
}

// Douglas-Peucker subdivision with an optional alternative for spans that
// cannot be represented by a chord within tolerance.
class PathReducer {
protected:
    const std::vector<Point>& samples;
    double tolerance;
    bool closed;
    std::vector<Anchor>& result;
    size_t work=0;

public:
    PathReducer(const std::vector<Point>& points,double tol,bool loop,std::vector<Anchor>& output)
        :samples(points),tolerance(tol),closed(loop),result(output) {}
    virtual ~PathReducer() = default;
protected:
    Point point(size_t i) const { return samples[i]; }
    virtual bool fitSpan(size_t,size_t,Point&,Point&,size_t&) const { return false; }

    static double distance(Point q,Point chord) {
        double d=chord.length();
        if (!d) return q.length();
        Point u=chord.unit();
        return (q-u*std::max(0.,std::min(d,q.dot(u)))).length();
    }

    bool span(size_t l,size_t r,unsigned depth=0) {
        if ((work+=r-l)>16000000) return false;
        Point a=point(l),chord=point(r)-a;
        double worst=0;
        size_t split=l;
        for (size_t i=l+1;i<r;++i) {
            double error=distance(point(i)-a,chord);
            if (error>worst) { worst=error; split=i; }
        }
        if (worst>tolerance) {
            Point b,c;
            if (fitSpan(l,r,b,c,split)) {
                result.back().cubic=true;
                result.back().out=b;
                result.emplace_back(point(r));
                result.back().in=c;
                return true;
            }
            if (depth>=24) split=(l+r)/2;
            return span(l,split,depth+1) && span(split,r,depth+1);
        }
        result.emplace_back(point(r));
        return true;
    }

public:
    bool run() {
        if (samples.size()<2) return false;
        size_t n=samples.size()-1;
        size_t far=0;
        for (size_t i=1;i<=n;++i) {
            if ((point(i)-point(0)).length()>(point(far)-point(0)).length()) far=i;
        }
        result.emplace_back(point(0));
        if (closed) {
            if (!far || !span(0,far) || !span(far,n)) return false;
            // Keep at least three distinct anchors even at a coarse tolerance.
            if (result.size()==3 && n>=3) {
                size_t pivot=0;
                double best=0;
                for (size_t i=1;i<n;++i) {
                    double h=distance(point(i)-point(0),point(far)-point(0));
                    if (h>best) { best=h; pivot=i; }
                }
                if (pivot && pivot!=far) {
                    result.clear();
                    result.emplace_back(point(0));
                    size_t a=std::min(far,pivot),b=std::max(far,pivot);
                    if (!span(0,a) || !span(a,b) || !span(b,n)) return false;
                }
            }
            result.front().in=result.back().in;
            result.pop_back();
        } else if (!span(0,n)) return false;
        return true;
    }
};

// Closed input accepts either convention. The reducer itself expects one
// explicit closing sample and returns the seam only once.
inline bool prepare(std::vector<Point>& points,double tolerance,bool closed) {
    if (!(tolerance>0) || !std::isfinite(tolerance)) return false;
    double length=0;
    for (size_t i=0;i<points.size();++i) {
        if (!std::isfinite(points[i].x) || !std::isfinite(points[i].y)) return false;
        if (i) length+=(points[i]-points[i-1]).length();
    }
    points.erase(std::unique(points.begin(),points.end()),points.end());
    if (closed && points.size()>1 && !(points.back()==points.front())) {
        length+=(points.front()-points.back()).length();
        points.push_back(points.front());
    }
    return std::isfinite(length);
}
} // namespace bmxpath
